#!/usr/bin/env bash
# Tests for the pre-publication scan. Personal-looking strings are built at
# run time or planted in temporary repositories only.
source "$(dirname "$0")/lib.sh"
SC="$RV_ROOT/scripts/dev/scrub-check.sh"
BAD_EMAIL="x@""gmail.com"

repo() {
  R="$SANDBOX/repo"; mkdir -p "$R"
  git -C "$R" init -q -b main
  git -C "$R" config user.name "Luis Mijangos"
  git -C "$R" config user.email "1+mijangos81@users.noreply.github.com"
  printf 'MIT License\n\nCopyright (c) 2026 Luis Mijangos\n' > "$R/LICENSE"
  printf '# demo\n\nBy Luis Mijangos\n\n/plugin marketplace add mijangos81/research-vault\n' > "$R/README.md"
  commit "base"
  : > "$SANDBOX/deny.txt"
}
commit() { git -C "$R" add -A && git -C "$R" commit -q -m "$1"; }
scan() { (cd "$R" && RV_DENYLIST="$SANDBOX/deny.txt" "$SC" "$@" 2>&1); }
rc_of() { (cd "$R" && RV_DENYLIST="$SANDBOX/deny.txt" "$SC" "$@" >/dev/null 2>&1); echo $?; }

test_clean_repo_passes() { repo; assert_eq 0 "$(rc_of)" "clean repo"; assert_eq 0 "$(rc_of --history)" "clean history"; }

test_personal_email_fails() {
  repo; mkdir -p "$R/skills/x"; printf 'contact %s\n' "$BAD_EMAIL" > "$R/skills/x/SKILL.md"; commit add
  assert_eq 1 "$(rc_of)" "personal email"
  assert_contains "$(scan)" "skills/x/SKILL.md" "hit names the file"
}

test_example_email_passes() {
  repo; printf 'ada@example.org grace@example.com 1+a@users.noreply.github.com\n' > "$R/notes.md"; commit add
  assert_eq 0 "$(rc_of)" "example and noreply domains allowed"
}

test_name_outside_allowlist_fails() {
  repo; mkdir -p "$R/skills/x"; printf 'Ask Luis first.\n' > "$R/skills/x/SKILL.md"; commit add
  assert_eq 1 "$(rc_of)" "name in a skill"
}

test_readme_only_byline_and_install_allowed() {
  repo; printf 'Thanks to Luis for the idea.\n' >> "$R/README.md"; commit add
  assert_eq 1 "$(rc_of)" "name elsewhere in README"
}

test_users_path_fails() {
  repo; printf 'see %s\n' "/Us""ers/someone/data" > "$R/notes.md"; commit add
  assert_eq 1 "$(rc_of)" "home path"
}

test_denylist_pattern_fails() {
  repo; printf 'Wombat Lab\n' > "$SANDBOX/deny.txt"; printf 'data from the wombat lab\n' > "$R/notes.md"; commit add
  assert_eq 1 "$(rc_of)" "denylist hit, case-insensitive"
}

test_history_catches_removed_hit() {
  repo; printf 'Wombat Lab\n' > "$SANDBOX/deny.txt"
  printf 'Wombat Lab\n' > "$R/notes.md"; commit add; rm "$R/notes.md"; commit remove
  assert_eq 0 "$(rc_of)" "working tree clean"
  assert_eq 1 "$(rc_of --history)" "history hit"
}

test_history_checks_author_email() {
  repo; printf 'x\n' > "$R/a.md"; git -C "$R" add -A; git -C "$R" -c user.email="$BAD_EMAIL" commit -q -m add
  assert_eq 1 "$(rc_of --history)" "author email"
}

test_history_checks_commit_message() {
  repo; printf 'Wombat Lab\n' > "$SANDBOX/deny.txt"; printf 'x\n' > "$R/a.md"; commit "notes from Wombat Lab"
  assert_eq 1 "$(rc_of --history)" "commit message"
}

test_missing_denylist_exit2() {
  repo; rm -f "$SANDBOX/deny.txt"
  assert_eq 2 "$(rc_of)" "missing denylist refused"
  assert_contains "$(scan)" "denylist" "message names the denylist"
}

test_no_denylist_flag_proceeds() {
  repo; rm -f "$SANDBOX/deny.txt"
  assert_eq 0 "$(rc_of --no-denylist)" "explicit opt-out scans the built-in rules"
  assert_eq 0 "$(rc_of --history --no-denylist)" "flags combine in any order"
}

run_tests
