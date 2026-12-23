#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
RVC="$RV_ROOT/scripts/rv-config"

test_path_uses_xdg() {
  assert_eq "$XDG_CONFIG_HOME/research-vault/config.json" "$("$RVC" path)" "config path"
}

test_set_get_roundtrip_with_space() {
  "$RVC" set vault_path "$SANDBOX/My Drive/vault"
  assert_eq "$SANDBOX/My Drive/vault" "$("$RVC" get vault_path)" "round trip"
}

test_set_keeps_other_keys() {
  "$RVC" set vault_path /tmp/v
  "$RVC" set crossref_email a@example.org
  assert_eq /tmp/v "$("$RVC" get vault_path)" "vault_path kept"
  assert_eq a@example.org "$("$RVC" get crossref_email)" "email set"
  "$RVC" set vault_path /tmp/w
  assert_eq /tmp/w "$("$RVC" get vault_path)" "vault_path updated"
  assert_eq a@example.org "$("$RVC" get crossref_email)" "email kept after update"
}

test_get_one_line_json() {
  mkdir -p "$XDG_CONFIG_HOME/research-vault"
  printf '{"vault_path":"/tmp/x","bib_path" : "/tmp/r.bib"}' > "$XDG_CONFIG_HOME/research-vault/config.json"
  assert_eq /tmp/x "$("$RVC" get vault_path)" "one-line vault_path"
  assert_eq /tmp/r.bib "$("$RVC" get bib_path)" "one-line bib_path"
}

test_get_missing_file_exit1() {
  local err
  err="$("$RVC" get vault_path 2>&1 >/dev/null)"; local rc=$?
  assert_eq 1 "$rc" "exit code"
  assert_eq "" "$err" "stderr"
}

test_get_missing_key_exit1() {
  "$RVC" set vault_path /tmp/v
  local err
  err="$("$RVC" get bib_path 2>&1 >/dev/null)"; local rc=$?
  assert_eq 1 "$rc" "exit code"
  assert_eq "" "$err" "stderr"
}

test_get_broken_file_exit1() {
  mkdir -p "$XDG_CONFIG_HOME/research-vault"
  printf '{"vault_path": ' > "$XDG_CONFIG_HOME/research-vault/config.json"
  local err
  err="$("$RVC" get vault_path 2>&1 >/dev/null)"; local rc=$?
  assert_eq 1 "$rc" "exit code"
  assert_eq "" "$err" "stderr"
}

test_set_rejects_quote_exit2() {
  "$RVC" set vault_path '/tmp/a"b' 2>/dev/null
  assert_eq 2 "$?" "quote rejected"
  "$RVC" set vault_path '/tmp/a\b' 2>/dev/null
  assert_eq 2 "$?" "backslash rejected"
}

test_set_rejects_unknown_key_exit2() {
  "$RVC" set colour blue 2>/dev/null
  assert_eq 2 "$?" "unknown key rejected"
}

test_language_accepts_en_es_only() {
  "$RVC" set language es
  assert_eq es "$("$RVC" get language)" "es stored"
  "$RVC" set language fr 2>/dev/null
  assert_eq 2 "$?" "fr rejected"
  assert_eq es "$("$RVC" get language)" "es kept after a rejected value"
}

test_state_dir_created() {
  local d
  d="$("$RVC" state-dir)"
  assert_eq "$XDG_STATE_HOME/research-vault" "$d" "state dir path"
  assert_file "$d" "state dir exists"
}

run_tests
