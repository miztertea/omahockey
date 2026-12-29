#!/bin/sh
# Usage: storage.sh <cache-dir> <tidy|clear> <max-bytes> <days>
# Tidying throws out the pictures nobody has asked for in that many days (0 for
# never) and pages over a week old, then the pictures unseen the longest until
# everything fits. Clearing throws out all we keep. Neither touches what isn't ours. Prints what's left in
# bytes, what's free on the disk, and the pictures that went.
[ -n "$1" ] && mkdir -p "$1" && cd "$1" || exit 1
what=$2 max=$3 days=$4

size() { find "$@" -type f -printf '%s\n' 2>/dev/null | awk '{ sum += $1 } END { printf "%.0f\n", sum }'; }
# Only names pictures.sh would give. One's time of access is when it was last
# asked for.
pictures() { find pictures -maxdepth 1 -type f ! -name '*[!A-Za-z0-9_.-]*' "$@" 2>/dev/null; }
drop() { while read -r name; do rm -f "pictures/$name" && echo "gone $name"; done; }

if [ "$what" = clear ]; then
  rm -rf league.json season.json usage.json logos pictures pages
else
  [ "$days" -eq 0 ] || pictures -atime "+$days" -printf '%f\n' | drop
  find pages -maxdepth 1 -type f -name '*-*' -mtime +7 -delete 2>/dev/null
  room=$((max - $(size league.json season.json usage.json logos pages)))
  pictures -printf '%A@ %s %f\n' | sort -rn |
    awk -v room="$room" '{ sum += $2 } sum > room { print $3 }' | drop
fi

echo "pictures $(size pictures)"
echo "logos $(size logos)"
echo "league $(size league.json season.json usage.json pages)"
echo "free $(df -B1 --output=avail . | tail -n 1)"
