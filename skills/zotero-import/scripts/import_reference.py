#!/usr/bin/env python3
"""
Verify a single bibliographic reference against CrossRef + OpenAlex, dedupe
against the local Zotero library, import it into Zotero My Library via the
connector endpoint and, only with --append-bib, append clean BibTeX to a .bib.

The .bib path and the CrossRef contact email come from the research-vault
config (bib_path, crossref_email); --bib overrides the path.

Usage:
  import_reference.py --citation "Beesley, A., ... NZ J Zool 50, 497-509 (2023)."
  import_reference.py --doi 10.1080/03014223.2023.2182332
  import_reference.py --citation "..." --append-bib --bib ~/research-vault/references.bib

Prints a single JSON object to stdout describing the outcome. Exit code is
always 0 so the caller can read the JSON; check the "status" field.

Outcome shapes:
  {"status":"imported","doi":...,"zotero_key":...,"bib_appended":true,"soft_warnings":[...]}
  {"status":"already-present","doi":...,"zotero_key":...}
  {"status":"ambiguous","reason":"...","crossref_doi":...,"openalex_doi":...,"mismatches":[...]}
  {"status":"not-found","query":"...","reason":"..."}
  {"status":"import-failed","doi":...,"http":...,"body":"..."}
"""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import urllib.parse
import urllib.request
import uuid
from typing import Any


SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
ZOTERO_BASE = "http://127.0.0.1:23119"
VERSION = "0.2.0"


# ---- Configuration (shared with the research-vault plugin) ---------------

def config_path() -> str:
    base = os.environ.get("XDG_CONFIG_HOME") or os.path.join(os.path.expanduser("~"), ".config")
    return os.path.join(base, "research-vault", "config.json")


def load_config() -> dict:
    """The research-vault config as a dict; {} if missing or unreadable."""
    try:
        with open(config_path(), "r", encoding="utf-8") as f:
            data = json.load(f)
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def user_agent(email: str | None) -> str:
    """CrossRef asks API clients to identify themselves; the email is optional."""
    base = f"research-vault-zotero-import/{VERSION}"
    return f"{base} (+mailto:{email})" if email else base


def default_bib() -> str | None:
    return load_config().get("bib_path") or None


USER_AGENT = user_agent(load_config().get("crossref_email"))


# ---- HTTP helpers --------------------------------------------------------

def http_get(url: str, accept: str = "application/json", retries: int = 2) -> tuple[int, bytes, str]:
    last_err = None
    for attempt in range(retries + 1):
        req = urllib.request.Request(
            url,
            headers={"User-Agent": USER_AGENT, "Accept": accept},
        )
        try:
            with urllib.request.urlopen(req, timeout=20) as resp:
                return resp.status, resp.read(), resp.geturl()
        except urllib.error.HTTPError as e:
            return e.code, e.read() if hasattr(e, "read") else b"", url
        except (TimeoutError, urllib.error.URLError) as e:
            last_err = e
            continue
    raise RuntimeError(f"GET {url} failed after {retries+1} attempts: {last_err}")


def http_post_json(url: str, payload: dict) -> tuple[int, bytes]:
    data = json.dumps(payload).encode()
    req = urllib.request.Request(
        url,
        data=data,
        headers={"Content-Type": "application/json", "User-Agent": USER_AGENT},
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return resp.status, resp.read()
    except urllib.error.HTTPError as e:
        return e.code, e.read() if hasattr(e, "read") else b""


def http_post_bibtex(url: str, bib: str) -> tuple[int, bytes]:
    req = urllib.request.Request(
        url,
        data=bib.encode(),
        headers={
            "Content-Type": "application/x-bibtex",
            "X-Zotero-Connector-API-Version": "3",
            "User-Agent": USER_AGENT,
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return resp.status, resp.read()
    except urllib.error.HTTPError as e:
        return e.code, e.read() if hasattr(e, "read") else b""


def head_redirect(url: str) -> tuple[int, str]:
    """Return (status, final_url) following one HTTP redirect."""
    try:
        out = subprocess.run(
            ["curl", "-sI", "-o", "/dev/null", "-w", "%{http_code}|%{redirect_url}", url],
            capture_output=True, text=True, timeout=15, check=True,
        ).stdout
        code, _, redirect = out.partition("|")
        return int(code or 0), redirect.strip()
    except Exception:
        return 0, ""


# ---- Citation parsing ----------------------------------------------------

YEAR_RX  = re.compile(r"\((\d{4})\)")
VOL_RX   = re.compile(r"\b(\d{1,4})\s*,\s*(\d{1,5}\s*[–-]\s*\d{1,5})")
DOI_RX   = re.compile(r"\b10\.\d{4,9}/\S+\b")


def parse_citation(text: str) -> dict:
    """Best-effort parse of a free-text citation into structured fields."""
    doi = None
    m = DOI_RX.search(text)
    if m:
        doi = m.group(0).rstrip(".,;)")

    year = None
    m = YEAR_RX.search(text)
    if m:
        year = int(m.group(1))

    volume, pages = None, None
    m = VOL_RX.search(text)
    if m:
        volume = m.group(1)
        pages = m.group(2).replace("–", "-").replace(" ", "")

    # Authors: surnames in "Surname, X." or "Surname, X. Y." form.
    surnames = re.findall(r"\b([A-Z][a-zA-Z'À-ſ\-]+)(?=\s*,\s*[A-Z]\.)", text)

    # Split into sentences without splitting inside initial sequences ("A. W.").
    # A period is a sentence boundary only if the character immediately before it
    # is NOT a lone uppercase letter (i.e., not an initial).
    sentences = []
    last = 0
    for m in re.finditer(r"\.\s+", text):
        prev = text[m.start() - 1] if m.start() > 0 else ""
        before2 = text[m.start() - 2 : m.start()] if m.start() >= 2 else ""
        # Skip if "X." (initial) — single uppercase letter preceded by space/comma/start
        if prev.isupper() and (len(before2) < 2 or not before2[0].isalpha() or before2[0].isspace() or before2[0] == ","):
            continue
        sentences.append(text[last : m.start()].strip())
        last = m.end()
    if text[last:].strip():
        sentences.append(text[last:].strip().rstrip("."))

    # Strip leading author block from any sentence that has one.
    # Authors look like "Surname, X." or "Surname, X. Y.", joined by ", ", " & ", or " and ".
    author_entry = r"[A-Z][a-zA-Z'\-]+,\s+(?:[A-Z]\.\s*)+"
    sep = r"(?:,\s+|\s*&\s+|\s+and\s+)"
    leading_authors_rx = re.compile(r"^(?:" + author_entry + sep + r")*" + author_entry)

    def strip_authors(s: str) -> str:
        m = leading_authors_rx.match(s)
        return s[m.end():].lstrip() if m else s

    # Title candidates: non-empty sentences without the year-in-parens (which marks the journal line).
    year_marker = f"({year})" if year else None
    candidates = [strip_authors(s) for s in sentences if year_marker not in s] if year_marker else \
                 [strip_authors(s) for s in sentences]
    candidates = [c for c in candidates if c]
    title_guess = max(candidates, key=len).strip().rstrip(".") if candidates else None

    return {
        "doi": doi,
        "year": year,
        "volume": volume,
        "pages": pages,
        "surnames": surnames,
        "title_guess": title_guess,
        "raw": text.strip(),
    }


# ---- CrossRef + OpenAlex -------------------------------------------------

def crossref_search(parsed: dict) -> list[dict]:
    params = {"rows": "3"}
    if parsed.get("title_guess"):
        params["query.bibliographic"] = parsed["title_guess"]
    if parsed.get("surnames"):
        params["query.author"] = " ".join(parsed["surnames"])
    url = "https://api.crossref.org/works?" + urllib.parse.urlencode(params)
    code, body, _ = http_get(url)
    if code != 200:
        return []
    return json.loads(body).get("message", {}).get("items", [])


def crossref_by_doi(doi: str) -> dict | None:
    code, body, _ = http_get(f"https://api.crossref.org/works/{urllib.parse.quote(doi, safe='')}")
    if code != 200:
        return None
    return json.loads(body).get("message")


def openalex_search(parsed: dict) -> list[dict]:
    if not parsed.get("title_guess"):
        return []
    params = {"search": parsed["title_guess"], "per-page": "3"}
    url = "https://api.openalex.org/works?" + urllib.parse.urlencode(params)
    code, body, _ = http_get(url)
    if code != 200:
        return []
    return json.loads(body).get("results", [])


def openalex_by_doi(doi: str) -> dict | None:
    code, body, _ = http_get(f"https://api.openalex.org/works/doi:{doi}")
    if code != 200:
        return None
    return json.loads(body)


# ---- Field match ---------------------------------------------------------

def normalise_pages(p: str) -> str:
    return (p or "").replace("–", "-").replace(" ", "").strip()


def field_match(parsed: dict, cr: dict) -> tuple[list[str], list[str]]:
    """Return (hard_mismatches, soft_mismatches)."""
    hard, soft = [], []
    cr_year = (cr.get("issued") or {}).get("date-parts", [[None]])[0][0]
    cr_journal = (cr.get("container-title") or [""])[0]
    cr_volume = cr.get("volume")
    cr_pages = normalise_pages(cr.get("page", ""))
    cr_surnames = [a.get("family", "") for a in cr.get("author", []) if a.get("family")]

    if parsed.get("year") and cr_year and parsed["year"] != cr_year:
        hard.append(f"year: user={parsed['year']} crossref={cr_year}")

    if parsed.get("surnames"):
        missing = [s for s in parsed["surnames"]
                   if not any(s.lower() == c.lower() for c in cr_surnames)]
        if missing:
            hard.append(f"missing_author_surnames={missing} crossref_surnames={cr_surnames}")

    if parsed.get("volume") and cr_volume and str(parsed["volume"]) != str(cr_volume):
        soft.append(f"volume: user={parsed['volume']} crossref={cr_volume}")

    if parsed.get("pages") and cr_pages and normalise_pages(parsed["pages"]) != cr_pages:
        soft.append(f"pages: user={parsed['pages']} crossref={cr_pages}")

    return hard, soft


# ---- Zotero dedupe + import ----------------------------------------------

def zotero_dedupe(doi: str) -> str | None:
    """Return Zotero item key if DOI already in My Library, else None.

    Uses Zotero's local web API (must be enabled in Zotero Settings → Advanced).
    BBT's item.search does a title-style quicksearch and does not index DOIs
    reliably, so we go through the local API which searches all fields.
    """
    url = (
        f"{ZOTERO_BASE}/api/users/0/items?"
        + urllib.parse.urlencode({"q": doi, "qmode": "everything", "format": "json", "limit": "50"})
    )
    try:
        code, body, _ = http_get(url, accept="application/json")
    except Exception:
        return None
    if code != 200:
        return None
    try:
        items = json.loads(body)
    except Exception:
        return None
    target = doi.strip().lower()
    for it in items:
        data = it.get("data", {}) if isinstance(it, dict) else {}
        if (data.get("DOI") or "").strip().lower() == target:
            return data.get("key") or it.get("key")
    return None


def fetch_clean_bibtex(doi: str) -> str:
    """Fetch BibTeX from doi.org and clean via the sibling cleaner script."""
    code, body, _ = http_get(f"https://doi.org/{doi}", accept="application/x-bibtex; charset=utf-8")
    if code != 200 or not body:
        raise RuntimeError(f"doi.org returned {code} for {doi}")
    raw = body.decode("utf-8", errors="replace")
    clean_path = os.path.join(SCRIPT_DIR, "clean_bibtex.py")
    proc = subprocess.run(
        ["python3", clean_path],
        input=raw, capture_output=True, text=True, check=True,
    )
    return proc.stdout.strip()


def append_to_bib(bib_path: str, bibtex: str, doi: str) -> bool:
    """Idempotent append. Returns True if the entry was added, False if already present."""
    with open(bib_path, "r", encoding="utf-8") as f:
        existing = f.read()
    if doi in existing:
        return False
    with open(bib_path, "a", encoding="utf-8") as f:
        if not existing.endswith("\n"):
            f.write("\n")
        f.write("\n" + bibtex + "\n")
    return True


def import_to_zotero(bibtex: str) -> tuple[int, dict | str]:
    """POST BibTeX to Zotero connector. Retry once on SESSION_EXISTS."""
    for _ in range(2):
        sid = str(uuid.uuid4())
        code, body = http_post_bibtex(
            f"{ZOTERO_BASE}/connector/import?session={sid}",
            bibtex,
        )
        text = body.decode("utf-8", errors="replace")
        if code == 201:
            try:
                return code, json.loads(text)
            except Exception:
                return code, text
        if code == 409 and "SESSION_EXISTS" in text:
            continue
        return code, text
    return code, text


# ---- Main pipeline -------------------------------------------------------

def run(citation: str | None, doi_input: str | None, bib_path: str, dry_run: bool, append_bib: bool = False) -> dict:
    parsed = parse_citation(citation or "")
    if doi_input:
        parsed["doi"] = doi_input

    # Find candidate DOI
    if parsed.get("doi"):
        cr_item = crossref_by_doi(parsed["doi"])
        if not cr_item:
            return {"status": "not-found", "query": parsed["doi"], "reason": "crossref_no_record_for_doi"}
        cr_doi = (cr_item.get("DOI") or "").lower()
    else:
        cr_hits = crossref_search(parsed)
        if not cr_hits:
            return {"status": "not-found", "query": parsed.get("title_guess") or parsed["raw"], "reason": "crossref_zero_hits"}
        cr_item = cr_hits[0]
        cr_doi = (cr_item.get("DOI") or "").lower()

    if not cr_doi:
        return {"status": "not-found", "query": parsed["raw"], "reason": "crossref_hit_missing_doi"}

    # Cross-check OpenAlex
    if parsed.get("doi"):
        oa = openalex_by_doi(cr_doi)
        oa_doi = (oa or {}).get("doi", "").replace("https://doi.org/", "").lower() if oa else ""
    else:
        oa_hits = openalex_search(parsed)
        oa_doi = ""
        if oa_hits:
            oa_doi = (oa_hits[0].get("doi") or "").replace("https://doi.org/", "").lower()

    if not oa_doi:
        return {
            "status": "ambiguous",
            "reason": "openalex_no_match",
            "crossref_doi": cr_doi,
            "openalex_doi": None,
        }
    if oa_doi != cr_doi:
        return {
            "status": "ambiguous",
            "reason": "crossref_openalex_doi_mismatch",
            "crossref_doi": cr_doi,
            "openalex_doi": oa_doi,
        }

    # Resolve check
    status, redirect = head_redirect(f"https://doi.org/{cr_doi}")
    if status < 200 or status >= 400 or not redirect:
        return {"status": "not-found", "query": cr_doi, "reason": f"doi_resolve_failed_http_{status}"}

    # Field match against the user's input
    hard, soft = field_match(parsed, cr_item)
    if hard:
        return {
            "status": "ambiguous",
            "reason": "field_mismatch",
            "crossref_doi": cr_doi,
            "openalex_doi": oa_doi,
            "mismatches": hard,
        }

    # Dedupe against Zotero
    existing_key = zotero_dedupe(cr_doi)
    if existing_key:
        return {"status": "already-present", "doi": cr_doi, "zotero_key": existing_key}

    if dry_run:
        return {
            "status": "would-import",
            "doi": cr_doi,
            "soft_warnings": soft,
            "redirect": redirect,
        }

    # Fetch + clean BibTeX, append to .bib, import to Zotero
    bibtex = fetch_clean_bibtex(cr_doi)
    # references.bib is a Better BibTeX auto-export of the whole library and is rewritten by
    # Zotero on every change, so appending here is redundant. Opt in with --append-bib.
    bib_appended = append_to_bib(bib_path, bibtex, cr_doi) if append_bib else False

    code, body = import_to_zotero(bibtex)
    if code != 201:
        return {
            "status": "import-failed",
            "doi": cr_doi,
            "http": code,
            "body": str(body)[:500],
            "bib_appended": bib_appended,
        }
    items = body if isinstance(body, list) else (body if isinstance(body, dict) else None)
    zotero_key = None
    if isinstance(items, list) and items:
        zotero_key = items[0].get("key")
    return {
        "status": "imported",
        "doi": cr_doi,
        "zotero_key": zotero_key,
        "bib_appended": bib_appended,
        "soft_warnings": soft,
    }


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--citation", help="Free-text bibliographic citation")
    ap.add_argument("--doi", help="DOI (skips title parsing)")
    ap.add_argument("--bib", default=default_bib(), help="Path to the .bib file (only used with --append-bib; default: bib_path in the research-vault config)")
    ap.add_argument("--append-bib", action="store_true", help="Also append the BibTeX entry to --bib (off by default: the file is a Better BibTeX auto-export)")
    ap.add_argument("--dry-run", action="store_true", help="Verify only; do not write")
    args = ap.parse_args()
    if args.append_bib and not args.bib:
        print("--append-bib needs a .bib path: pass --bib or set bib_path with setup-vault", file=sys.stderr)
        sys.exit(2)
    if not args.citation and not args.doi:
        print(json.dumps({"status": "error", "reason": "need_citation_or_doi"}))
        return
    result = run(args.citation, args.doi, args.bib, args.dry_run, args.append_bib)
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()
