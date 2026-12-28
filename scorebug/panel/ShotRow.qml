import QtQuick
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// A shot: whose, what kind and what came of it, from how far, and when. A click
// on a goal opens it, and on any other the player's page.
Rectangle {
  id: row

  required property var bug
  required property var shot            // see Shots.js
  required property var goal            // that it was, see Linescore.goals, or null
  required property bool hasClip
  required property string when
  required property string distance
  property alias pointedAt: mouse.containsMouse
  signal opened()
  readonly property var kit: bug.kitFor(bug[shot.side].abbrev)

  height: bug.px(30)
  color: goal ? Qt.alpha(bug.gold, pointedAt ? 0.34 : 0.17) : Qt.rgba(1, 1, 1, pointedAt ? 0.18 : 0.05)

  Rectangle {
    id: badge
    width: row.bug.px(54); height: parent.height
    color: Qt.darker(row.kit.primary, 1.45)
    Logo { anchors.fill: parent; source: row.kit.logo }
  }
  component Words: BugText { bug: row.bug; anchors.verticalCenter: parent.verticalCenter; size: 19 }
  Words {
    id: who
    x: badge.width + row.bug.px(10)
    text: [row.shot.number && "#" + row.shot.number, row.shot.who].filter(Boolean).join("  ")
    color: "#FFFFFF"
  }
  Words {
    anchors { left: who.right; leftMargin: row.bug.px(12); right: play.left; rightMargin: row.bug.px(8) }
    elide: Text.ElideRight
    text: Format.shot(row.shot, row.goal, row.bug.strings)
    bold: false
    color: row.goal ? "#FFFFFF" : "#B0B0B0"
  }
  Words { id: play; anchors.right: feet.left; text: row.hasClip ? "▶" : ""; color: row.bug.gold }
  Words {
    id: feet
    anchors.right: time.left
    width: row.bug.px(70)
    horizontalAlignment: Text.AlignRight
    text: row.distance
    color: "#FFFFFF"
  }
  Words {
    id: time
    anchors { right: parent.right; rightMargin: row.bug.px(12) }
    width: row.bug.px(98)
    horizontalAlignment: Text.AlignRight
    text: row.when
    bold: false
    color: "#D8D8D8"
  }
  ClickArea {
    id: mouse
    enabled: row.goal !== null || row.shot.player !== ""
    onClicked: row.goal ? row.opened() : row.bug.playerAsked(row.shot.player)
  }
}
