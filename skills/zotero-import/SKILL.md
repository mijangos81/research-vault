---
name: zotero-import
description: Verify and import scientific references into the user's Zotero library from pasted citations or DOIs. Takes authoritative metadata from CrossRef and OpenAlex, requires both sources to agree on the DOI and doi.org to resolve it before anything is written, checks for duplicates in the library, and reports each reference as imported, already-present, ambiguous or not-found. Use when the user pastes one or more citations and asks to add them to Zotero, the reference library or a .bib file ("add these refs to Zotero", "import this citation"). Also use for the Spanish requests "agrega estas referencias a Zotero", "importa esta cita".
---

# zotero-import

**Language:** if the session context says `research-vault: language: es`, or the user writes in Spanish, read `SKILL.es.md` in this folder and follow it instead of the rest of this file.

Adds references to Zotero in a way that cannot invent a DOI or pick the wrong paper silently. The work is done by a bundled script, one call per reference; do not reimplement its steps inline, because quoting bugs in ad-hoc shell commands have corrupted BibTeX before (`\textit` turned into a tab).

What leaves the machine: the citation text or DOI goes to CrossRef, OpenAlex and doi.org. Everything else talks to the local Zotero app on `127.0.0.1:23119`.

## Prerequisites (check once per session, before the first reference)

- **Zotero desktop is running**, with the **Better BibTeX** plugin installed.
- **Zotero's local API is enabled:** Zotero Settings → Advanced → "Allow other applications on this computer to communicate with Zotero". Without it, duplicate detection silently misses existing entries.

```bash
curl -sf -m 3 -X POST "http://127.0.0.1:23119/better-bibtex/json-rpc" \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"user.groups","params":[],"id":1}' >/dev/null \
  && echo "Zotero + Better BibTeX: ok" || echo "Zotero + Better BibTeX: not reachable (start Zotero)"
curl -sf -m 3 "http://127.0.0.1:23119/api/users/0/items?limit=1" >/dev/null \
  && echo "Local API: ok" || echo "Local API: not enabled (needed for duplicate checks)"
```

If either fails, tell the user what to fix and stop.

## Running it

The script sits in this skill's `scripts/` folder (under the "Base directory for this skill" shown when the skill loads):

```bash
python3 "<skill dir>/scripts/import_reference.py" --citation "<full citation text>"
python3 "<skill dir>/scripts/import_reference.py" --doi 10.1080/03014223.2023.2182332
python3 "<skill dir>/scripts/import_reference.py" --doi <doi> --dry-run   # verify only, write nothing
```

It prints one JSON object, for example:

```
{"status":"imported","doi":"10.1080/...","zotero_key":"6SUIIPZY","bib_appended":false,"soft_warnings":[]}
{"status":"already-present","doi":"10.1080/...","zotero_key":"6SUIIPZY"}
```

**The .bib file.** Most users keep a Better BibTeX auto-export of their library; Zotero then rewrites the file a few seconds after each import, so the script does not touch it by default. Pass `--append-bib` only when the `.bib` is not an auto-export. The path comes from `--bib` or from `bib_path` in the research-vault config (set by setup-vault); `--append-bib` without either exits with code 2.

The contact email (`crossref_email` in the config, optional) is sent in the User-Agent of every lookup, so CrossRef, OpenAlex and doi.org all receive it; CrossRef and OpenAlex ask API clients to identify themselves.

## How verification works

The script applies six checks in order, and each one blocks a failure that has happened:

1. **DOIs come from CrossRef only.** CrossRef is the DOI registry, so a DOI it returns is registered; a DOI is never constructed or guessed.
2. **CrossRef and OpenAlex must agree on the DOI.** Title searches can match several real papers with overlapping titles; two independent sources agreeing catches the wrong-paper hit that CrossRef's ranking alone lets through.
3. **`https://doi.org/<DOI>` must resolve.** A well-formed DOI can still be withdrawn or never finalised.
4. **Fields must match the user's input.** A different year or a missing author surname rejects the match; volume and page differences pass as soft warnings, since journal-side typos are common.
5. **Duplicates are checked before writing**, by DOI through the local API. Zotero's import endpoint does not deduplicate, and Better BibTeX's search matches titles, not DOIs.
6. **Fail closed.** When in doubt the script returns `ambiguous` or `not-found` and writes nothing.

## Outcomes

| Status | What to do |
|---|---|
| `imported` | Success bucket: DOI and Zotero key. |
| `already-present` | Skip bucket: the existing Zotero key. |
| `ambiguous` | Report what disagreed (CrossRef vs OpenAlex DOI, or the mismatched field) and ask the user. Do not retry blindly. |
| `not-found` | Report the parsed query and the reason; suggest pasting the DOI if they have it. |
| `import-failed` / connection refused mid-batch | Zotero's local server has hung (seen after several imports in a row). Ask the user to restart Zotero, wait for the local API check to pass, then rerun only the unprocessed references. |

## Batches

For N references, call the script N times, then give one report:

```
Zotero import report (4 references)

Imported (2)
  - 10.1080/03014223.2023.2182332 — Beesley et al. 2023 (Zotero: 6SUIIPZY)
  - 10.1111/mec.16785 — García et al. 2023 (Zotero: ABC123XY)
Already present (1)
  - 10.1093/bioinformatics/btab123 — existing key XYZ456AB
Ambiguous (1)
  - "Population structure in ..." — CrossRef 10.1111/x, OpenAlex 10.1101/y
```

End with one line: counts per bucket.

## Rules

- Import only. Never modify or delete existing Zotero entries; the user merges duplicates in Zotero's Duplicate Items pane.
- One reference per script call; one item per Zotero import request.
- BibTeX comes from DOI content negotiation (`Accept: application/x-bibtex`), the authoritative serialisation, never from CrossRef's JSON.
- Never skip the two-source agreement or the doi.org check, even when the user is in a hurry.
