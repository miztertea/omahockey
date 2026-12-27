#!/bin/sh
# Usage: pictures.sh <cache-dir> <curl-protocols> [<name> <address>]...
# Keeps a local copy of each picture, refreshed after a week if it's still asked
# for, and marks when that was for storage.sh, which throws them out. Prints
# those on disk of the ones asked for.
dir=$1/pictures proto=$2
shift 2
mkdir -p "$dir" || exit 1
new=$(mktemp -d "$dir/.new.XXXXXX") || exit 1
trap 'rm -rf "$new"' EXIT

names=
count=$#
while [ "$count" -gt 0 ]; do
  name=$1 address=$2
  shift 2
  count=$((count - 2))
  case $name in *[!A-Za-z0-9_.-]* | "" | [.-]*) continue ;; esac
  names="$names $name"
  [ -n "$(find "$dir/$name" -mtime -7 2>/dev/null)" ] || set -- "$@" -o "$new/$name" "$address"
done
[ $# -eq 0 ] || curl -fsSLZ --parallel-max 10 --proto "$proto" --max-time 10 --max-filesize 3000000 "$@"

for file in "$new"/*; do
  # Only what starts like a PNG or a JPEG.
  case $(head -c 3 "$file" 2>/dev/null | od -An -tx1) in
    " 89 50 4e" | " ff d8 ff") mv -f "$file" "$dir/" ;;
  esac
done

for name in $names; do
  [ -s "$dir/$name" ] && touch -a "$dir/$name" && echo "$name"
done
exit 0
