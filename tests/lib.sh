# Test helpers for research-vault. Source from a tests/test_*.sh file, define
# test_* functions, then call run_tests at the end.
RV_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0
FAIL=0
CURRENT_TEST=""

pass() { PASS=$((PASS + 1)); }
fail() { FAIL=$((FAIL + 1)); printf 'FAIL [%s]: %s\n' "$CURRENT_TEST" "$1" >&2; }

assert_eq() { if [ "$1" = "$2" ]; then pass; else fail "$3 (expected [$1], got [$2])"; fi; }
assert_contains() { case "$1" in *"$2"*) pass ;; *) fail "$3 (missing [$2])" ;; esac; }
assert_not_contains() { case "$1" in *"$2"*) fail "$3 (unexpected [$2])" ;; *) pass ;; esac; }
assert_file() { if [ -e "$1" ] || [ -L "$1" ]; then pass; else fail "${2:-expected file} $1"; fi; }
assert_no_file() { if [ -e "$1" ]; then fail "${2:-unexpected file} $1"; else pass; fi; }

# Fresh temp dirs per test; config and state never touch the real $HOME.
mk_sandbox() {
  SANDBOX="$(mktemp -d)"
  export SANDBOX
  export XDG_CONFIG_HOME="$SANDBOX/config"
  export XDG_STATE_HOME="$SANDBOX/state"
  export HOME_FAKE="$SANDBOX/home"
  mkdir -p "$HOME_FAKE"
}

run_tests() {
  local t
  for t in $(declare -F | awk '{print $3}' | grep '^test_'); do
    CURRENT_TEST="$t"
    mk_sandbox
    cd "$RV_ROOT" || exit 1
    "$t"
    rm -rf "$SANDBOX"
  done
  cd "$RV_ROOT" || exit 1
  printf '%s: %d passed, %d failed\n' "$(basename "$0")" "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ]
}
