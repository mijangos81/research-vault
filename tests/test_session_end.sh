#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
HOOK="$RV_ROOT/hooks/session-end"
FIX="$RV_ROOT/tests/fixtures"

marker_for() { printf '%s/research-vault/markers/%s.marker' "$XDG_STATE_HOME" "$(printf '%s' "$1" | cksum | awk '{print $1}')"; }
configure() { "$RV_ROOT/scripts/rv-config" set vault_path "$SANDBOX/vault"; }
end_session() { printf '{"session_id":"s1","transcript_path":"%s","cwd":"%s","hook_event_name":"SessionEnd","reason":"exit"}' "$2" "$1" | "$HOOK"; }

test_plain_session_writes_marker() {
  configure
  end_session /w/proj "$FIX/transcript_plain.jsonl"
  assert_file "$(marker_for /w/proj)" "marker written"
  assert_contains "$(cat "$(marker_for /w/proj)" 2>/dev/null)" "cwd=/w/proj" "marker cwd line"
  assert_contains "$(cat "$(marker_for /w/proj)" 2>/dev/null)" "ended=" "marker ended line"
}

test_skill_session_no_marker() {
  configure
  end_session /w/proj "$FIX/transcript_skill.jsonl"
  assert_no_file "$(marker_for /w/proj)" "no marker after capture skill"
}

test_hub_edit_session_no_marker() {
  configure
  end_session /w/proj "$FIX/transcript_hub_edit.jsonl"
  assert_no_file "$(marker_for /w/proj)" "no marker after hub edit"
}

test_activity_write_no_marker() {
  configure
  end_session /w/proj "$FIX/transcript_activity_write.jsonl"
  assert_no_file "$(marker_for /w/proj)" "no marker after activity write"
}

test_kept_session_clears_old_marker() {
  configure
  end_session /w/proj "$FIX/transcript_plain.jsonl"
  end_session /w/proj "$FIX/transcript_skill.jsonl"
  assert_no_file "$(marker_for /w/proj)" "old marker cleared"
}

test_no_config_noop() {
  end_session /w/proj "$FIX/transcript_plain.jsonl"
  assert_eq 0 "$?" "exit code"
  assert_no_file "$(marker_for /w/proj)" "no marker without config"
}

test_missing_transcript_noop() {
  configure
  end_session /w/proj "$SANDBOX/nope.jsonl"
  assert_eq 0 "$?" "exit code"
  assert_no_file "$(marker_for /w/proj)" "no marker without transcript"
}

test_never_fails() {
  local err
  err="$(printf '' | "$HOOK" 2>&1)"; local rc=$?
  assert_eq 0 "$rc" "exit code on empty stdin"
  assert_eq "" "$err" "no output on empty stdin"
}

test_edit_with_leading_flag_no_marker() {
  configure
  end_session /w/proj "$FIX/transcript_edit_replace_all_first.jsonl"
  assert_no_file "$(marker_for /w/proj)" "no marker when replace_all precedes file_path"
}

test_slash_command_skill_no_marker() {
  configure
  end_session /w/proj "$FIX/transcript_slash_command.jsonl"
  assert_no_file "$(marker_for /w/proj)" "no marker after a skill run as a slash command"
}

run_tests
