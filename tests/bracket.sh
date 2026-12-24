#!/bin/sh
# sh tests/bracket.sh <out.png>
# Draws the playoff bracket projected, part clinched, under way and won into one
# picture, offscreen, and fails if any of it logs an error. Needs an installed
# Omarchy; logos come from the plugin's cache.
root=$(cd "$(dirname "$0")/.." && pwd); out=$(realpath -m "$1")
shell=${OMARCHY_PATH:-/usr/share/omarchy}/shell
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for i in "$shell"/*; do [ "$(basename "$i")" = shell.qml ] || ln -s "$i" "$tmp/"; done
cat > "$tmp/shell.qml" <<Q
import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "file://$root" as App
import "file://$root/Playoffs.js" as Playoffs
ShellRoot { FloatingWindow { implicitWidth: 100; implicitHeight: 100
  Rectangle { id: sheet; width: grid.width + 60; height: grid.height + 60; color: Commons.Color.popups.background
    Translations { id: cat; directory: "file://$root/i18n" }
    function at(what) {
      var d = Playoffs.demo()
      if (what === "won") return d
      d.year = 2027
      for (var l in d.series) if (what !== "on" || l > "J") {
        if (l > "H") delete d.series[l]; else if (what !== "on") d.series[l].forEach(t => t.wins = 0)
      }
      if (what === "on") d.series.J[1].wins = d.series.J[0].wins = 2
      if (what === "projected") { d.clinched = []; d.over = false }
      if (what === "filling") { d.clinched = ["CAR", "COL", "DAL", "MTL", "OTT"]; d.over = false }
      return d
    }
    Grid { id: grid; x: 30; y: 30; columns: 2; spacing: 50
      Repeater { model: ["projected", "filling", "on", "won"]
        delegate: App.PlayoffsTab { required property string modelData; width: 1000; strings: cat; source: sheet.at(modelData)
          feed: ({ config: { teams: ["CAR", "BOS"] }, logo: a => "file://$HOME/.cache/omarchy/miztertea.omahockey/logos/" + a + ".svg" }) } } }
  Timer { interval: 1500; running: true; onTriggered: sheet.grabToImage(r => { r.saveToFile("$out"); console.log("drawn"); Qt.quit() }) } } } }
Q
log=$(QT_QPA_PLATFORM=offscreen timeout 30 qs -p "$tmp" --no-color 2>&1)
bad=$(printf '%s\n' "$log" | grep -E "ERROR|Error:|Unable to|Cannot |unavailable|Binding loop")
[ -z "$bad" ] || { printf '%s\n' "$bad" | sort | uniq -c >&2; exit 1; }
printf '%s\n' "$log" | grep -q drawn || { printf '%s\n' "$log" >&2; exit 1; }
echo "bracket ok"
