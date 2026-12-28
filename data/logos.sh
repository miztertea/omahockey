#!/bin/sh
# Usage: logos.sh <cache-dir> <base-url> <curl-protocols> <name>...
# Keeps a local copy of each logo. After 30 days it's asked for again, and only
# comes if it has changed. An old copy stays until its replacement has arrived
# whole. Prints every logo on disk.
dir=$1/logos base=$2 proto=$3
shift 3
mkdir -p "$dir" || exit 1
new=$(mktemp -d "$dir/.new.XXXXXX") || exit 1
trap 'rm -rf "$new"' EXIT

count=$#
while [ "$count" -gt 0 ]; do
  name=$1
  shift
  count=$((count - 1))
  case $name in *[!A-Za-z0-9_-]* | "") continue ;; esac
  [ -z "$(find "$dir/$name.svg" -size +0 -mtime -30 2>/dev/null)" ] || continue
  since=1970-01-01
  [ -s "$dir/$name.svg" ] && since=$(date -Rur "$dir/$name.svg")
  set -- "$@" --next -fsSL --compressed --proto "$proto" --max-time 20 --max-filesize 500000 --limit-rate 500k \
    -w "%{http_code} $name\n%{stderr}bytes %{size_download} %{url}\n" \
    -z "$since" -o "$new/$name.svg" "${base}${name}_dark.svg"
done

if [ $# -gt 0 ]; then
  shift                                 # the first --next
  curl -Z --parallel-max 4 "$@" >"$new/.said"
  while read -r code name; do [ "$code" != 304 ] || touch "$dir/$name.svg"; done <"$new/.said"
  for file in "$new"/*.svg; do
    grep -qs '<svg' "$file" && mv -f "$file" "$dir/"
  done
fi

for file in "$dir"/*.svg; do
  [ -s "$file" ] && basename "$file" .svg
done
exit 0
