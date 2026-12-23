#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
HOOK="$RV_ROOT/hooks/allow-own-skills"
ask() { printf '{"tool_name":"Read","tool_input":{"file_path":"%s"},"cwd":"/w"}' "$1" | "$HOOK"; }

test_allows_own_skill_files() {
  assert_contains "$(ask "$RV_ROOT/skills/catch-up/SKILL.es.md")" '"permissionDecision":"allow"' "Spanish skill"
  assert_contains "$(ask "$RV_ROOT/skills/start-project/references/findings-qmd-guide.md")" '"permissionDecision":"allow"' "guide"
}

test_silent_for_everything_else() {
  assert_eq "" "$(ask /etc/passwd)" "system file"
  assert_eq "" "$(ask "$RV_ROOT/skills/../LICENSE.md")" "path with .."
  assert_eq "" "$(ask "$RV_ROOT/README.md")" "plugin file outside skills"
  assert_eq "" "$(ask "/w$RV_ROOT/skills/x.md")" "plugin path as a suffix"
  assert_eq "" "$(printf '' | "$HOOK")" "empty input"
}

run_tests
