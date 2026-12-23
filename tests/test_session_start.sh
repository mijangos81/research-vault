#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
HOOK="$RV_ROOT/hooks/session-start"
RVC="$RV_ROOT/scripts/rv-config"
NO_VAULT='research-vault: no vault is configured yet. When the user first asks to capture, log, track a project or catch up, offer to run the setup-vault skill.'

start_session() { printf '{"session_id":"s2","transcript_path":"/t.jsonl","cwd":"%s","hook_event_name":"SessionStart","source":"startup"}' "$1" | "$HOOK"; }
marker_for() { printf '%s/research-vault/markers/%s.marker' "$XDG_STATE_HOME" "$(printf '%s' "$1" | cksum | awk '{print $1}')"; }
plant_marker() { mkdir -p "$XDG_STATE_HOME/research-vault/markers"; printf 'cwd=%s\nended=2026-01-05T10:00:00Z\n' "$1" > "$(marker_for "$1")"; }

test_no_config_message() {
  assert_eq "$NO_VAULT" "$(start_session /w/proj)" "no-config message"
}

test_broken_config_message_no_stderr() {
  mkdir -p "$XDG_CONFIG_HOME/research-vault"
  printf '{"vault_path": ' > "$XDG_CONFIG_HOME/research-vault/config.json"
  local out err
  out="$(start_session /w/proj 2>/dev/null)"
  err="$(start_session /w/proj 2>&1 >/dev/null)"
  assert_eq "$NO_VAULT" "$out" "broken config treated as unconfigured"
  assert_eq "" "$err" "no stderr"
}

test_missing_vault_dir_message() {
  "$RVC" set vault_path "$SANDBOX/gone"
  assert_eq "research-vault: the configured vault $SANDBOX/gone does not exist. Offer to run the setup-vault skill." \
    "$(start_session /w/proj)" "missing vault message"
}

test_configured_prints_path_with_space_and_rules() {
  mkdir -p "$SANDBOX/My Drive/vault"
  "$RVC" set vault_path "$SANDBOX/My Drive/vault"
  local out
  out="$(start_session /w/proj)"
  assert_eq "research-vault: vault at $SANDBOX/My Drive/vault (config: $XDG_CONFIG_HOME/research-vault/config.json)." \
    "$(printf '%s\n' "$out" | head -n 1)" "first line"
  assert_contains "$out" "research-vault rules for this session:" "rules injected"
  assert_contains "$out" "use the catch-up skill" "catch-up rule present"
  assert_not_contains "$out" "previous session in this folder" "no reminder without marker"
}

test_marker_for_cwd_reminds_and_clears() {
  mkdir -p "$SANDBOX/vault"; "$RVC" set vault_path "$SANDBOX/vault"
  plant_marker /w/proj
  local out
  out="$(start_session /w/proj)"
  assert_contains "$out" "research-vault: the previous session in this folder ended at 2026-01-05T10:00:00Z without a capture, an activity log or a tracker update. If it did something worth keeping, offer: Capture? (L/P/I/T/D/skip)" "reminder"
  assert_no_file "$(marker_for /w/proj)" "marker cleared"
}

test_marker_for_other_cwd_untouched() {
  mkdir -p "$SANDBOX/vault"; "$RVC" set vault_path "$SANDBOX/vault"
  plant_marker /w/other
  local out
  out="$(start_session /w/proj)"
  assert_not_contains "$out" "previous session in this folder" "no reminder for another folder"
  assert_file "$(marker_for /w/other)" "other marker kept"
}

test_spanish_rules_and_reminder() {
  mkdir -p "$SANDBOX/vault"; "$RVC" set vault_path "$SANDBOX/vault"; "$RVC" set language es
  plant_marker /w/proj
  local out
  out="$(start_session /w/proj)"
  assert_contains "$out" "research-vault: language: es" "language announced"
  assert_contains "$out" "Reglas de research-vault para esta sesión:" "Spanish rules"
  assert_not_contains "$out" "research-vault rules for this session:" "English rules left out"
  assert_contains "$out" "¿Capturar? (A/P/I/C/D/omitir)" "Spanish reminder offer"
}

test_empty_stdin_exit0() {
  local err
  err="$(printf '' | "$HOOK" 2>&1 >/dev/null)"; local rc=$?
  assert_eq 0 "$rc" "exit code"
  assert_eq "" "$err" "no stderr"
}

run_tests
