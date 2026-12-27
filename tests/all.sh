#!/bin/sh
# Every test there is that needs no screen, side by side.
cd "$(dirname "$0")/.." || exit 1
sh tests/lint.sh & lint=$!
node --test tests/unit/*.test.js tests/shell/*.test.js
tests=$?
wait $lint && exit $tests
