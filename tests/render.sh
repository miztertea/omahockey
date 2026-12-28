#!/bin/sh
# sh tests/render.sh <Sheet> <out.png> [argument...]
# Draws one of the sheets in tests/render offscreen, and fails if anything in it
# logs an error. Needs an installed Omarchy; logos come from the plugin's cache.
#   sh tests/render.sh Designs designs.png [--low] [--80s] [situation...]
#   sh tests/render.sh Panels panels.png
#   sh tests/render.sh Brackets brackets.png
# With OFFLINE=1 it asks the NHL for nothing, and draws no logos or photos.
set -e
here=$(cd "$(dirname "$0")" && pwd)
sheet=$1; out=$(realpath -m "$2"); shift 2

# A shell of our own around Omarchy's modules.
shell=${OMARCHY_PATH:-/usr/share/omarchy}/shell
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for i in "$shell"/*; do [ "$(basename "$i")" = shell.qml ] || ln -s "$i" "$tmp/"; done
cat > "$tmp/shell.qml" <<Q
import Quickshell
import "file://$here/render"
ShellRoot { FloatingWindow { $sheet {} } }
Q

log=$(OUT=$out ARGS="$*" QT_QPA_PLATFORM=offscreen timeout 30 qs -p "$tmp" --no-color 2>&1 |
  grep -vE 'HYPRLAND_INSTANCE_SIGNATURE|/backgrounds?(/|$)') || true   # without a desktop or its wallpapers
if printf '%s\n' "$log" | grep -E "ERROR|Error:|Unable to|Cannot |unavailable|Binding loop" >&2; then exit 1; fi
printf '%s\n' "$log" | grep -q "drawn: $sheet" || { printf '%s\n' "$log" >&2; exit 1; }
echo "$sheet ok"
