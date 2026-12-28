import QtQuick
import "../../lib"
import "../parts"

// A line about a penalty or a shot: whose, what it was, and when, with room for
// more before that.
Rectangle {
  id: row

  required property var bug
  required property string team
  required property var event           // with who, and their number
  property string what: ""
  property color whatColor: "#B0B0B0"
  property string when: ""
  property alias clickable: mouse.enabled
  property alias pointedAt: mouse.containsMouse
  default property alias cells: more.data
  signal clicked()
  readonly property var kit: bug.kitFor(team)

  height: bug.px(30)
  color: Qt.rgba(1, 1, 1, pointedAt ? 0.18 : 0.05)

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
    text: [row.event.number && "#" + row.event.number, row.event.who || row.bug.strings.t("bench")]
      .filter(Boolean).join("  ")
    color: "#FFFFFF"
  }
  Words {
    anchors { left: who.right; leftMargin: row.bug.px(12); right: more.left; rightMargin: row.bug.px(8) }
    elide: Text.ElideRight
    text: row.what
    bold: false
    color: row.whatColor
  }
  Row { id: more; anchors { right: time.left; verticalCenter: parent.verticalCenter } }
  Words {
    id: time
    anchors { right: parent.right; rightMargin: row.bug.px(12) }
    width: row.bug.px(100)
    horizontalAlignment: Text.AlignRight
    text: row.when
    bold: false
    color: "#D8D8D8"
  }
  ClickArea { id: mouse; onClicked: row.clicked() }
}
