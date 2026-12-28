#!/bin/sh
# Every test there is that needs no screen, a file at a time: some go by the clock.
cd "$(dirname "$0")/.." || exit 1
sh tests/lint.sh || failed=1
node --test --test-concurrency=1 tests/unit/*.test.js tests/shell/*.test.js || failed=1
exit ${failed:-0}
