#!/bin/sh
# Usage: logos.sh <cache-dir> <base-url> <curl-protocols> <ABBR>...
# Keeps a local copy of each team logo, refreshed after 30 days. An old copy
# stays until its replacement has arrived whole. Prints every logo on disk.
dir=$1/logos base=$2 proto=$3
shift 3
mkdir -p "$dir" || exit 1
for team in "$@"; do
  case $team in *[!A-Z]* | "") continue ;; esac
  [ -n "$(find "$dir/$team.svg" -size +0 -mtime -30 2>/dev/null)" ] && continue
  (
    new=$(mktemp "$dir/.$team.XXXXXX") || exit
    if curl -fsSL --proto "$proto" --max-time 10 --max-filesize 500000 -o "$new" "$base${team}_dark.svg" &&
      grep -q '<svg' "$new"; then
      mv -f "$new" "$dir/$team.svg"
    else
      rm -f "$new"
    fi
  ) &
done
wait
for file in "$dir"/*.svg; do
  [ -s "$file" ] && basename "$file" .svg
done
exit 0
