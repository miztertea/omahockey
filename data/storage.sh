#!/bin/sh
# Usage: storage.sh <cache-dir> [clear]
# Prints how many bytes the files we keep take up, after deleting them if asked.
# Only ever touches our own.
[ -n "$1" ] && mkdir -p "$1" && cd "$1" || exit 1
[ "$2" != clear ] || rm -rf league.json logos pictures
find league.json logos pictures -type f -printf '%s\n' 2>/dev/null | awk '{ sum += $1 } END { print sum + 0 }'
