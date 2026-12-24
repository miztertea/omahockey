#!/bin/sh
# sh tests/looks.sh <out.png> [state...]
# Draws every scorebug design in every situation into one picture, offscreen,
# and fails if any of it logs an error. LOW=1 draws them as they are along the
# bottom of the screen. Needs an installed Omarchy; logos come
# from the plugin's cache.
root=$(cd "$(dirname "$0")/.." && pwd); out=$(realpath -m "$1"); shift
[ $# -gt 0 ] || set -- live pp en int so ot final next pregame list tray goal win
shell=${OMARCHY_PATH:-/usr/share/omarchy}/shell
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for i in "$shell"/*; do [ "$(basename "$i")" = shell.qml ] || ln -s "$i" "$tmp/"; done
states=$(printf '"%s",' "$@")
cat > "$tmp/shell.qml" <<Q
import QtQuick
import Quickshell
import qs.Commons
import "file://$root" as App
import "file://$root/League.js" as League
import "file://$root/Demo.js" as Demo
ShellRoot { FloatingWindow { implicitWidth: 100; implicitHeight: 100
  Rectangle { id: sheet; width: grid.width + 40; height: grid.height + 40; color: "#5A6B78"; signal celebrate()
    Translations { id: cat; directory: "file://$root/i18n" }
    Grid { id: grid; x: 20; y: 20; columns: 6; columnSpacing: 24; rowSpacing: 18
      Repeater { model: [$states]; delegate: Repeater { id: line; required property string modelData
        model: Object.keys(League.STYLES)
        delegate: Item {
          id: cell; required property string modelData; readonly property string what: line.modelData
          readonly property bool panel: what === "list" || what === "tray"
          width: panel ? bug.implicitWidth : bug.stripItem.width; height: bug.implicitHeight + 4
          App.ScoreBug { id: bug; x: (parent.width - width) / 2; y: low ? parent.height - h : 0; unit: 1; look: cell.modelData; strings: cat; low: "$LOW" === "1"
            logoFor: a => "file://$HOME/.cache/omarchy/miztertea.omahockey/logos/" + a + ".svg"
            records: ({ TOR: "12-21-6", CAR: "27-6-3" }); winText: "CANES WIN"
            mode: cell.what === "next" ? "next" : "game"
            nextGame: ({ away: "TOR", home: "CAR", start: Date.parse("2026-12-26T19:00:00") })
            game: { var w = cell.what, g = Demo.game(w === "win" ? "won" : w === "tray" || w === "next" || w === "pregame" || w === "goal" ? "live" : w); if (w === "pregame") { g.state = "PRE"; g.start = Date.parse("2026-12-26T19:00:00"); g.home.score = g.away.score = 0 } return g }
            clockSeconds: game.seconds; ppSeconds: game.situation ? game.situation.seconds : -1
            board: cell.what === "live" ? [] : Demo.board(game, Date.now()); listOpen: cell.what === "list"; trayOpen: cell.what === "tray"; clickable: true
            Connections { target: sheet; function onCelebrate() { if (cell.what === "goal") bug.celebrate("home", true, false); if (cell.what === "win") bug.celebrateWin("home") } } } } } } } }
  Timer { interval: 1000; running: true; onTriggered: { sheet.celebrate(); shot.start() } }
  Timer { id: shot; interval: 900; onTriggered: sheet.grabToImage(r => { r.saveToFile("$out"); console.log("drawn"); Qt.quit() }) } } }
Q
log=$(QT_QPA_PLATFORM=offscreen timeout 30 qs -p "$tmp" --no-color 2>&1)
bad=$(printf '%s\n' "$log" | grep -E "ERROR|Error:|Unable to|Cannot |unavailable|Binding loop")
[ -z "$bad" ] || { printf '%s\n' "$bad" | sort | uniq -c >&2; exit 1; }
printf '%s\n' "$log" | grep -q drawn || { printf '%s\n' "$log" >&2; exit 1; }
echo "looks ok"
