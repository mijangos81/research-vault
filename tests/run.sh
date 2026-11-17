#!/usr/bin/env bash
# Run every test suite: bash, Python, Node. Exit non-zero if any fails.
cd "$(dirname "$0")/.." || exit 1
status=0
for t in tests/test_*.sh; do
  [ -e "$t" ] || continue
  bash "$t" || status=1
done
if ls tests/test_*.py >/dev/null 2>&1; then
  python3 -I -m unittest discover -s tests -p 'test_*.py' || status=1
fi
if ls tests/*.test.cjs >/dev/null 2>&1; then
  node --test tests/*.test.cjs || status=1
fi
if [ "$status" -eq 0 ]; then echo "run.sh: all suites passed"; else echo "run.sh: FAILED"; fi
exit $status
