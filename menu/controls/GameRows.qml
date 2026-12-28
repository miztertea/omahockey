import QtQuick
import Quickshell

// A list of games, each with its bell.
Repeater {
  id: rows

  required property var lines           // see Feed.lineOf
  required property var strings
  required property var feed
  required property real now
  property string selected: ""          // the one that's up, by id
  property real rowH: Infinity          // at most
  signal picked(string id)
  signal rung(string id)

  // A game that changes keeps its row.
  model: ScriptModel { values: rows.lines; objectProp: "id" }
  delegate: GameRow {
    required property var modelData
    entry: modelData
    strings: rows.strings
    feed: rows.feed
    unit: Math.min(width / 380, rows.rowH / 34)
    now: rows.now
    selected: modelData.id === rows.selected
    onPicked: rows.picked(modelData.id)
    onRung: rows.rung(modelData.id)
  }
}
