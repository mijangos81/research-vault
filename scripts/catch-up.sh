#!/usr/bin/env bash
# catch-up.sh [--project NAME] [--days N]
#
# Gather what a new session needs to resume a project: its tracker block,
# its recent activity, its newest knowledge entries and its git state.
# Prints six sections in a fixed order (## project, ## tracker, ## activity,
# ## knowledge, ## git, ## flags) for the catch-up skill to summarise.
# Read-only. Always exits 0 unless the arguments are wrong.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RVC="$ROOT/scripts/rv-config"

project="" days=30
while [ $# -gt 0 ]; do
  case "$1" in
    --project) [ $# -ge 2 ] || exit 2; project=$2; shift 2 ;;
    --days) [ $# -ge 2 ] || exit 2; days=$2; shift 2 ;;
    *) echo "usage: catch-up.sh [--project NAME] [--days N]" >&2; exit 2 ;;
  esac
done
case "$days" in '' | *[!0-9]*) echo "catch-up.sh: --days needs a whole number" >&2; exit 2 ;; esac

flags=()
phys() { (cd "$1" 2>/dev/null && pwd -P); }

vault="$("$RVC" get vault_path 2>/dev/null)" || vault=""
if [ -z "$vault" ] || [ ! -d "$vault" ]; then vault=""; flags+=(no-vault); fi

# The project folder: the one linked from the vault when --project names it,
# otherwise the git root (or the current folder) the session started in.
if [ -n "$project" ]; then
  base=""
  if [ -n "$vault" ] && [ -L "$vault/knowledge/$project.md" ]; then
    base="$(dirname "$(readlink "$vault/knowledge/$project.md")")"
    [ -d "$base" ] || base=""
  fi
  [ -n "$base" ] || flags+=(no-project-folder)
  git_root=""
  [ -n "$base" ] && { git_root="$(git -C "$base" rev-parse --show-toplevel 2>/dev/null)" || git_root=""; }
else
  git_root="$(git rev-parse --show-toplevel 2>/dev/null)" || git_root=""
  base="${git_root:-$PWD}"
  here="$(phys "$base")"
  if [ "$here" = "$(phys "$HOME")" ] || [ "$here" = "/" ] || { [ -n "$vault" ] && [ "$here" = "$(phys "$vault")" ]; }; then
    flags+=(no-project)
  else
    project="$(basename "$base")"
  fi
fi

# Lines of projects.md outside HTML comments, as "kept" (others blanked).
uncommented() {
  awk '{ line=$0; if (inc) { if (index(line, "-->")) inc=0; print ""; next }
         if (index(line, "<!--")) { if (!index(line, "-->")) inc=1; print ""; next }
         print line }' "$1"
}

tracker_block() {
  uncommented "$vault/projects.md" | awk -v h="## $1" '
    on && (/^---[[:space:]]*$/ || /^## / || /^# /) { exit }
    on { print }
    { sub(/[[:space:]]+$/, "") } $0 == h { on=1; print }'
}

activity_lines() { # all of a project's activity lines as "date HH:MM — text"
  local f d
  for f in "$vault"/activity/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9].md; do
    [ -f "$f" ] || continue
    d="$(basename "$f" .md)"
    awk -v p="## [[$1]]" -v d="$d" '
      /^## / { on = (index($0, p) == 1); next }
      on && /^- [0-9][0-9]:[0-9][0-9] — / { sub(/^- /, ""); print d " " $0 }' "$f"
  done | sort -r
}

# Windows longer than about a century mean "everything" (BSD date cannot go
# back past 1900); if neither date syntax works, include everything too.
if [ "$days" -gt 36500 ]; then
  cutoff="0000-00-00"
else
  cutoff="$(date -v-"${days}"d +%Y-%m-%d 2>/dev/null || date -d "-${days} days" +%Y-%m-%d 2>/dev/null)" || cutoff=""
  [ -n "$cutoff" ] || cutoff="0000-00-00"
fi
block="" activity="" newest_activity=""
if [ -n "$vault" ] && [ -n "$project" ]; then
  [ -f "$vault/projects.md" ] && block="$(tracker_block "$project")"
  all="$(activity_lines "$project")"
  newest_activity="$(printf '%s\n' "$all" | head -n 1 | cut -c1-10)"
  activity="$(printf '%s\n' "$all" | awk -v c="$cutoff" 'substr($0,1,10) >= c' | head -n 10)"
  if [ -z "$block" ]; then
    flags+=(no-tracker-block)
  elif [ -n "$newest_activity" ]; then
    # Only the Where I left off line dates the tracker; a Deadline is in the future by design.
    tracked="$(printf '%s\n' "$block" | grep -E '^- \*\*Where I left off:\*\*' | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | sort -r | head -n 1)"
    [ -n "$tracked" ] || tracked="$(date -r "$vault/projects.md" +%Y-%m-%d 2>/dev/null)"
    if [ -n "$tracked" ] && [[ "$newest_activity" > "$tracked" ]]; then flags+=(tracker-may-be-stale); fi
  fi
fi

knowledge=""
if [ -n "$project" ] && [ -n "$base" ]; then
  if [ -f "$base/KNOWLEDGE.md" ]; then
    knowledge="$(grep -E '^- (\[[ xX]\] )?\*\*[0-9]{4}-[0-9]{2}-[0-9]{2}\*\*' "$base/KNOWLEDGE.md" \
      | awk '{ match($0, /[0-9]{4}-[0-9]{2}-[0-9]{2}/); print substr($0, RSTART, 10) "\t" $0 }' \
      | sort -r -s -k1,1 | cut -f2- | head -n 5)"
  else
    flags+=(no-knowledge-file)
  fi
fi

gitinfo=""
if [ -z "$base" ]; then
  :
elif [ -n "$git_root" ]; then
  gitinfo="$(git -C "$git_root" status -sb 2>/dev/null | head -n 15)"
  if git -C "$git_root" rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
    gitinfo="$gitinfo"$'\n'"unpushed: $(git -C "$git_root" rev-list --count '@{u}..HEAD')"
  else
    gitinfo="$gitinfo"$'\n'"unpushed: no-upstream"
  fi
else
  flags+=(not-a-git-repo)
fi

if [ -z "$project" ] && [ -n "$vault" ] && [ -f "$vault/projects.md" ]; then
  active="$(uncommented "$vault/projects.md" | awk '
    /^## / { name=substr($0, 4); next }
    /^- \*\*Status:\*\* Active/ && name != "" { printf "%s%s", sep, name; sep=", "; name="" }')"
  block="active projects: ${active:-none}"
fi

out() { printf '## %s\n%s\n' "$1" "${2:-(none)}"; }
out project "$project"
out tracker "$block"
out activity "$activity"
out knowledge "$knowledge"
out git "$gitinfo"
out flags "$(printf '%s\n' "${flags[@]+"${flags[@]}"}")"
exit 0
