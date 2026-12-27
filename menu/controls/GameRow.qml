import QtQuick
import qs.Commons
import "../../data/Game.js" as Game
import "../../data/Schedule.js" as Schedule
import "../../scorebug"

// A game with its bell. A click opens it, and a right click is the bell's.
Item {
  id: row

  required property var entry           // see Schedule.line
  required property var strings
  required property var feed
  property real unit: 1
  property alias now: bug.now
  property alias selected: bug.selected
  signal picked()
  signal rung()

  readonly property bool over: Game.isFinal(entry.state)

  width: parent.width; height: bug.height

  MiniBug {
    id: bug
    width: parent.width - bell.width - Style.space(4); height: implicitHeight
    unit: row.unit
    themed: true
    entry: row.entry
    strings: row.strings
    kitFor: row.feed.kit
    onClicked: row.picked()
  }
  GameBell {
    id: bell
    visible: !row.over
    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
    strings: row.strings
    on: Schedule.hasBell(row.entry, row.feed.config)
    onClicked: row.rung()
  }
  TapHandler { enabled: !row.over; acceptedButtons: Qt.RightButton; onTapped: row.rung() }
}
