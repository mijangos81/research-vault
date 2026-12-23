#!/usr/bin/env bash
# setup-vault.sh VAULT_PATH [--language en|es] [--crossref-email EMAIL] [--bib PATH]
#
# Create (or refresh) a research-vault at VAULT_PATH and record it in the
# config. User files are copied only when missing and never overwritten; the
# dashboard files are always refreshed, because they belong to the plugin.
# The language sets the text of new files, the dashboard and the session rules;
# file and field names are the same in every language. Default: the language
# already in the config, else en.
# Prints one line per file: created / kept / updated <relative path>.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RVC="$ROOT/scripts/rv-config"
TPL="$ROOT/templates/vault"

USER_FILES=(Learnings.md "Problems solved.md" Ideas.md Tips.md Decisions.md projects.md activity/activity-log.md)
DASHBOARD_FILES=(projects-dashboard.html parser.js start-dashboard.sh)

usage() { echo "usage: setup-vault.sh VAULT_PATH [--language en|es] [--crossref-email EMAIL] [--bib PATH]" >&2; exit 2; }

expand() {
  local p=$1
  case "$p" in
    "~") p="$HOME" ;;
    "~/"*) p="$HOME/${p#\~/}" ;;
  esac
  case "$p" in /*) ;; *) p="$PWD/$p" ;; esac
  while [ "${#p}" -gt 1 ] && [ "${p%/}" != "$p" ]; do p="${p%/}"; done
  printf '%s' "$p"
}

vault="" email="" bib="" language=""
while [ $# -gt 0 ]; do
  case "$1" in
    --language) [ $# -ge 2 ] || usage; language=$2; shift 2 ;;
    --crossref-email) [ $# -ge 2 ] || usage; email=$2; shift 2 ;;
    --bib) [ $# -ge 2 ] || usage; bib=$2; shift 2 ;;
    -*) usage ;;
    *) [ -z "$vault" ] || usage; vault=$1; shift ;;
  esac
done
[ -n "$vault" ] || usage
[ -n "$language" ] || language="$("$RVC" get language 2>/dev/null)" || language=en
case "$language" in
  en) USER_TPL="$TPL" ;;
  es) USER_TPL="$ROOT/templates/vault-es" ;;
  *) usage ;;
esac

vault="$(expand "$vault")"
if [ -e "$vault" ] && [ ! -d "$vault" ]; then
  echo "setup-vault: $vault exists and is not a folder" >&2; exit 2
fi
case "$vault/" in
  "$ROOT/"*) echo "setup-vault: the vault cannot live inside the plugin folder ($ROOT)" >&2; exit 2 ;;
esac

mkdir -p "$vault/knowledge" "$vault/activity" || exit 1

for f in "${USER_FILES[@]}"; do
  if [ -e "$vault/$f" ]; then
    echo "kept $f"
  else
    cp "$USER_TPL/$f" "$vault/$f" || exit 1
    echo "created $f"
  fi
done
for f in "${DASHBOARD_FILES[@]}"; do
  if [ -e "$vault/$f" ]; then state=updated; else state=created; fi
  cp "$TPL/$f" "$vault/$f" || exit 1
  echo "$state $f"
done
# The dashboard takes its language from the page's lang attribute.
if [ "$language" != en ]; then
  sed "s/<html lang=\"en\">/<html lang=\"$language\">/" "$TPL/projects-dashboard.html" > "$vault/projects-dashboard.html" || exit 1
fi
chmod +x "$vault/start-dashboard.sh"

"$RVC" set vault_path "$vault" || exit 1
"$RVC" set language "$language" || exit 1
[ -z "$email" ] || "$RVC" set crossref_email "$email" || exit 1
[ -z "$bib" ] || "$RVC" set bib_path "$(expand "$bib")" || exit 1
echo "config $("$RVC" path)"
