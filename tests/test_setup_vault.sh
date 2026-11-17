#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
SETUP="$RV_ROOT/scripts/setup-vault.sh"
RVC="$RV_ROOT/scripts/rv-config"

assert_vault() {
  local v=$1 f
  for f in Learnings.md "Problems solved.md" Ideas.md Tips.md Decisions.md projects.md \
           activity/activity-log.md projects-dashboard.html parser.js start-dashboard.sh; do
    assert_file "$v/$f" "vault file"
  done
  assert_file "$v/knowledge" "knowledge dir"
}

test_fresh_vault_created() {
  "$SETUP" "$SANDBOX/vault" >/dev/null
  assert_vault "$SANDBOX/vault"
  assert_eq "$SANDBOX/vault" "$("$RVC" get vault_path)" "config vault_path"
}

test_tilde_expanded() {
  HOME="$HOME_FAKE" "$SETUP" '~/rv' >/dev/null
  assert_eq "$HOME_FAKE/rv" "$("$RVC" get vault_path)" "tilde expanded"
  assert_file "$HOME_FAKE/rv/projects.md" "vault under fake home"
}

test_relative_path_made_absolute() {
  (cd "$SANDBOX" && "$SETUP" rel >/dev/null)
  assert_eq "$SANDBOX/rel" "$("$RVC" get vault_path)" "relative made absolute"
}

test_path_with_space() {
  "$SETUP" "$SANDBOX/My Drive/vault" >/dev/null
  assert_vault "$SANDBOX/My Drive/vault"
  assert_eq "$SANDBOX/My Drive/vault" "$("$RVC" get vault_path)" "config path with space"
}

test_rerun_keeps_user_content() {
  "$SETUP" "$SANDBOX/vault" >/dev/null
  printf -- '- **2026-01-05** [[demo]]: Keep me. #test\n' >> "$SANDBOX/vault/Learnings.md"
  local out
  out="$("$SETUP" "$SANDBOX/vault")"
  assert_contains "$(cat "$SANDBOX/vault/Learnings.md")" "Keep me." "user entry kept"
  assert_contains "$out" "kept Learnings.md" "reports kept"
  assert_contains "$out" "updated parser.js" "dashboard refreshed"
}

test_optional_keys() {
  "$SETUP" "$SANDBOX/vault" --crossref-email a@example.org --bib "$SANDBOX/refs.bib" >/dev/null
  assert_eq a@example.org "$("$RVC" get crossref_email)" "email stored"
  assert_eq "$SANDBOX/refs.bib" "$("$RVC" get bib_path)" "bib stored"
}

test_refuses_file_path_exit2() {
  : > "$SANDBOX/afile"
  "$SETUP" "$SANDBOX/afile" >/dev/null 2>&1
  assert_eq 2 "$?" "file path refused"
}

test_refuses_inside_plugin_exit2() {
  "$SETUP" "$RV_ROOT/vault-inside" >/dev/null 2>&1
  assert_eq 2 "$?" "path inside plugin refused"
  assert_no_file "$RV_ROOT/vault-inside" "nothing created inside plugin"
}

test_template_parses() {
  local n
  n="$(node -e "const p=require('$RV_ROOT/templates/vault/parser.js');const t=require('fs').readFileSync('$RV_ROOT/templates/vault/projects.md','utf8');console.log(p.parseMarkdown(t).length+','+p.parseQuickTasks(t).length)")"
  assert_eq "0,0" "$n" "empty template parses to no projects and no tasks"
}

run_tests
