import QtQuick
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// A penalty: whose, what for, how long and when. A click opens the player's page.
Rectangle {
  id: row

  required property var bug
  required property var penalty         // see Events.js
  readonly property var kit: bug.kitFor(penalty.team)

  width: parent.width; height: bug.px(30)
  color: Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.18 : 0.05)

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
    text: [row.penalty.number && "#" + row.penalty.number, row.penalty.who].filter(Boolean).join("  ")
    color: "#FFFFFF"
  }
  Words {
    anchors { left: who.right; leftMargin: row.bug.px(12); right: length.left; rightMargin: row.bug.px(8) }
    elide: Text.ElideRight
    text: row.penalty.what
    bold: false
    color: "#B0B0B0"
  }
  Words {
    id: length
    anchors.right: time.left
    text: row.bug.strings.t(row.penalty.major ? "major" : "minor").arg(row.penalty.mins)
    color: row.bug.amber
  }
  Words {
    id: time
    anchors { right: parent.right; rightMargin: row.bug.px(12) }
    width: row.bug.px(100)
    horizontalAlignment: Text.AlignRight
    text: Format.goalTime(row.penalty, row.bug.strings)
    bold: false
    color: "#D8D8D8"
  }
  ClickArea { id: mouse; enabled: row.penalty.player !== ""; onClicked: row.bug.playerAsked(row.penalty.player) }
}
