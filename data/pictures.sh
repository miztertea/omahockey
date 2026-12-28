#!/bin/sh
# Usage: pictures.sh <cache-dir> <curl-protocols> [<name> <address>]...
# Keeps a local copy of each picture. Without protocols it only looks on the
# disk, and marks when that was for storage.sh, which throws them out. Prints
# those on disk of the ones asked for, and "old" after one to ask about again.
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
  # Each is a request of its own, so that it can ask for what's newer than our copy.
  since=1970-01-01
  [ -s "$dir/$name" ] && since=$(date -Rur "$dir/$name")
  set -- "$@" --next -fsSL --proto "$proto" --max-time 20 --max-filesize 3000000 --limit-rate 500k \
    -w "%{http_code} $name\n%{stderr}bytes %{size_download} %{url}\n" -z "$since" -o "$new/$name" "$address"
done

if [ -n "$proto" ] && [ $# -gt 0 ]; then
  shift                                 # the first --next
  curl -Z --parallel-max 4 "$@" >"$new/.said"
  # The same as ours: good for another week.
  while read -r code name; do [ "$code" != 304 ] || touch -m "$dir/$name"; done <"$new/.said"
  for file in "$new"/*; do
    # Only what starts like a PNG or a JPEG.
    case $(head -c 3 "$file" 2>/dev/null | od -An -tx1) in
      " 89 50 4e" | " ff d8 ff") mv -f "$file" "$dir/" ;;
    esac
  done
fi

for name in $names; do
  [ -s "$dir/$name" ] || continue
  touch -a "$dir/$name"
  # The league's thumbnails never change: another one has another address.
  case $name in image_*) echo "$name"; continue ;; esac
  [ -n "$(find "$dir/$name" -mtime -7)" ] && echo "$name" || echo "$name old"
done
exit 0
