#!/bin/sh
# Copy this checkout over the installed plugin and restart the shell, which
# keeps a service's old QML until it does.
set -e
src=$(cd "$(dirname "$0")/.." && pwd)
dst=$HOME/.config/omarchy/plugins/miztertea.omahockey
omarchy plugin validate "$src"
mkdir -p "$dst"
cp -r "$src"/*.qml "$src"/*.js "$src"/manifest.json "$src"/i18n "$src"/scripts "$dst"/
omarchy restart shell
