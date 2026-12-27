#!/bin/sh
# Every test there is that needs no screen.
cd "$(dirname "$0")/.." || exit 1
sh tests/lint.sh || failed=1
node --test tests/unit/*.test.js tests/shell/*.test.js || failed=1
exit ${failed:-0}
