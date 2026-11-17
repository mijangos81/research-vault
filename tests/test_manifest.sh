#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

test_validate_passes() {
  claude plugin validate "$RV_ROOT" >/dev/null 2>&1
  assert_eq 0 "$?" "claude plugin validate"
}

test_plugin_json_fields() {
  local f="$RV_ROOT/.claude-plugin/plugin.json"
  assert_contains "$(cat "$f" 2>/dev/null)" '"name": "research-vault"' "plugin name"
  assert_contains "$(cat "$f" 2>/dev/null)" '"version": "0.1.0"' "plugin version"
}

test_marketplace_lists_plugin() {
  local m
  m="$(cat "$RV_ROOT/.claude-plugin/marketplace.json" 2>/dev/null)"
  assert_contains "$m" '"name": "research-vault"' "marketplace plugin name"
  assert_contains "$m" '"source": "./"' "marketplace plugin source"
}

run_tests
