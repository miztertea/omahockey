#!/bin/sh
# qmllint over the plugin, with Omarchy's own modules at hand. Fails on anything
# but what it can't know: Quickshell's types that it takes for plain objects.
# And no line over 120 wide, in the scripts either.
cd "$(dirname "$0")/.." || exit 1
shell=${OMARCHY_PATH:-/usr/share/omarchy}/shell
modules=$(mktemp -d)
trap 'rm -rf "$modules"' EXIT
for name in Commons Ui; do
  mkdir -p "$modules/qs/$name"
  cp "$shell/$name"/*.qml "$shell/$name"/*.js "$modules/qs/$name" 2>/dev/null
  {
    echo "module qs.$name"
    for file in "$shell/$name"/*.qml; do
      grep -q '^pragma Singleton' "$file" && printf 'singleton '
      echo "$(basename "$file" .qml) 1.0 $(basename "$file")"
    done
  } >"$modules/qs/$name/qmldir"
done

found=$(find . -name '*.qml' -not -path './tests/*' -exec /usr/lib/qt6/bin/qmllint -I "$modules" -I /usr/lib/qt6/qml \
  --unqualified disable {} + 2>&1 | grep -E '^(Warning|Error)' | grep -vE \
  'on type "QObject"|PostReloadHook was not found|modelData from GlobalShortcut|Translations|PanelWindow')
long=$(find . -name '*.qml' -o -name '*.js' -o -name '*.sh' | grep -v '/recordings/' |
  xargs awk 'length > 120 { print FILENAME ":" FNR ": over 120 wide" }')
[ -z "$found$long" ] || { printf '%s\n' "$found" "$long"; exit 1; }
