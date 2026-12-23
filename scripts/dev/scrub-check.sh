#!/usr/bin/env bash
# scrub-check.sh [--history] [--no-denylist] — pre-publication scan for personal details.
#
# Run from inside the repository. Scans tracked files (and, with --history,
# every added line, commit message and author/committer identity in the whole
# history) for:
#   - email addresses other than @example.org, @example.com and GitHub noreply
#   - home-folder paths (/Users/<name>, /home/<name>)
#   - the maintainer's name or handle outside the authorship allowlist
#   - extra patterns, one extended regex per line, from the private denylist
#     at ${RV_DENYLIST:-$HOME/.config/research-vault-dev/denylist.txt}
#     (kept outside the repository, because the list itself is private)
# The denylist is required: without it the scan cannot see collaborator or
# employer names, so a missing file exits 2 unless --no-denylist is given.
# Prints "<where>: <rule>: <text>" per hit. Exit 1 on any hit, 0 if clean.
set -u
top="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "scrub-check: not inside a git repository" >&2; exit 2; }
cd "$top" || exit 2

history=0 use_denylist=1
for arg in "$@"; do
  case "$arg" in
    --history) history=1 ;;
    --no-denylist) use_denylist=0 ;;
    *) echo "usage: scrub-check.sh [--history] [--no-denylist]" >&2; exit 2 ;;
  esac
done
denylist="${RV_DENYLIST:-$HOME/.config/research-vault-dev/denylist.txt}"
if [ "$use_denylist" -eq 1 ] && [ ! -f "$denylist" ]; then
  echo "scrub-check: denylist not found at $denylist; set RV_DENYLIST, or pass --no-denylist to scan without it" >&2
  exit 2
fi

EMAIL='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
ALLOWED_EMAIL='@(example\.(org|com)|users\.noreply\.github\.com)$'
HOMEPATH='/Users/[A-Za-z]|/home/[a-z]'
NAME='Luis|Mijangos|mijangos81'
# Files that must name the maintainer (authorship) or must spell the name out
# to guard against it (leak tests and this script).
NAME_FILES='^(LICENSE|\.claude-plugin/[^/]*\.json|scripts/dev/scrub-check\.sh|tests/test_scrub_check\.sh|tests/skill_formats\.test\.cjs|tests/test_zotero_config\.py)$'

hits=0
report() { printf '%s: %s: %s\n' "$1" "$2" "$(printf '%s' "$3" | cut -c1-160)"; hits=$((hits + 1)); }

name_allowed() { # name_allowed PATH LINE
  printf '%s' "$1" | grep -qE "$NAME_FILES" && return 0
  if [ "$1" = README.md ] || [ "$1" = README.es.md ]; then
    case "$2" in *mijangos81/research-vault* | "By Luis Mijangos"* | "Por Luis Mijangos"*) return 0 ;; esac
  fi
  return 1
}

tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT

# One stream of everything to scan: "<where>\t<path>\t<text>" per line.
{
  while IFS= read -r -d '' f; do
    [ -f "$f" ] || continue
    grep -Iq . "$f" 2>/dev/null || continue   # skip binary and empty files
    awk -v p="$f" '{ print p ":" NR "\t" p "\t" $0 }' "$f"
  done < <(git ls-files -z)
  if [ "$history" -eq 1 ]; then
    # Every line ever added, attributed to the file it was added to.
    git log --all -p --format='' --no-color 2>/dev/null | awk '
      /^\+\+\+ b\// { path = substr($0, 7); next }
      /^\+\+\+ /    { path = ""; next }
      /^\+/ && path != "" { print "history:" path "\t" path "\t" substr($0, 2) }'
    git log --all --format='%B' 2>/dev/null | awk '{ print "history:commit-message\t\t" $0 }'
  fi
} > "$tmp/stream"
cut -f3- "$tmp/stream" > "$tmp/text"

hit() { # hit LINE_NUMBER RULE
  local meta text
  meta="$(sed -n "${1}p" "$tmp/stream")"
  text="$(sed -n "${1}p" "$tmp/text")"
  report "${meta%%$'\t'*}" "$2" "$text"
}
path_of() { sed -n "${1}p" "$tmp/stream" | cut -f2; }

# Emails outside the allowed domains.
grep -noE "$EMAIL" "$tmp/text" | while IFS=: read -r n e; do
  printf '%s' "$e" | grep -qE "$ALLOWED_EMAIL" || echo "$n"
done | sort -un > "$tmp/email"
while read -r n; do hit "$n" email; done < "$tmp/email"

# Home-folder paths.
while IFS=: read -r n _; do hit "$n" home-path; done < <(grep -nE "$HOMEPATH" "$tmp/text")

# The maintainer's name outside the authorship allowlist.
while IFS=: read -r n _; do
  name_allowed "$(path_of "$n")" "$(sed -n "${n}p" "$tmp/text")" || hit "$n" name
done < <(grep -niE "$NAME" "$tmp/text")

# Private denylist (blank lines dropped: an empty pattern would match everything).
if [ "$use_denylist" -eq 1 ]; then
  grep -v '^[[:space:]]*$' "$denylist" > "$tmp/deny"
  if [ -s "$tmp/deny" ]; then
    while IFS=: read -r n _; do hit "$n" denylist; done < <(grep -niE -f "$tmp/deny" "$tmp/text")
  fi
fi

# Author and committer identities: names may be the maintainer's; emails must be allowed.
if [ "$history" -eq 1 ]; then
  while IFS='|' read -r ae ce; do
    for e in "$ae" "$ce"; do
      printf '%s' "$e" | grep -qE "$ALLOWED_EMAIL" || report "history:identity" email "$e"
    done
  done < <(git log --all --format='%ae|%ce' 2>/dev/null | sort -u)
fi

if [ "$hits" -gt 0 ]; then
  echo "scrub-check: $hits hit(s)"
  exit 1
fi
echo "scrub-check: clean"
exit 0
