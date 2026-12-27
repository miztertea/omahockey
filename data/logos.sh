#!/bin/sh
# Usage: logos.sh <cache-dir> <base-url> <curl-protocols> <name>...
# Keeps a local copy of each logo, refreshed after 30 days. An old copy
# stays until its replacement has arrived whole. Prints every logo on disk.
dir=$1/logos base=$2 proto=$3
shift 3
mkdir -p "$dir" || exit 1

stale=
for name in "$@"; do
  case $name in *[!A-Za-z0-9_-]* | "") continue ;; esac
  [ -n "$(find "$dir/$name.svg" -size +0 -mtime -30 2>/dev/null)" ] || stale=$stale,$name
done
if [ -n "$stale" ]; then
  new=$(mktemp -d "$dir/.new.XXXXXX") || exit 1
  trap 'rm -rf "$new"' EXIT
  # All in one go: curl fills in the braces, and the #1.
  curl -fsSLZ --proto "$proto" --max-time 10 --max-filesize 500000 \
    -o "$new/#1.svg" "$base{${stale#,}}_dark.svg"
  for file in "$new"/*.svg; do
    grep -qs '<svg' "$file" && mv -f "$file" "$dir/"
  done
fi

for file in "$dir"/*.svg; do
  [ -s "$file" ] && basename "$file" .svg
done
exit 0
