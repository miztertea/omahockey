import QtQuick
import "../../data/Teams.js" as Teams
import "../../lib"
import "../parts"

// Which of the two teams a page is about.
Row {
  id: pick

  required property var bug
  required property string side
  signal picked(string side)

  width: parent?.width ?? 0
  spacing: bug.px(8)

  Repeater {
    model: [pick.bug.away, pick.bug.home]
    delegate: Rectangle {
      id: half
      required property var modelData
      readonly property bool on: modelData.side === pick.side
      width: (pick.width - pick.spacing) / 2; height: pick.bug.px(36)
      radius: pick.bug.px(6)
      color: on || mouse.containsMouse ? modelData.primary : Qt.rgba(1, 1, 1, 0.06)
      border.color: on ? pick.bug.gold : "transparent"
      border.width: Math.max(1, pick.bug.px(2))
      Row {
        anchors.centerIn: parent
        spacing: pick.bug.px(8)
        Logo {
          anchors.verticalCenter: parent.verticalCenter
          height: pick.bug.px(30); width: pick.bug.px(42)
          source: half.modelData.kit.logo
        }
        BugText {
          bug: pick.bug
          anchors.verticalCenter: parent.verticalCenter
          text: Teams.nickname(half.modelData.abbrev)
          size: 21
          color: half.on || mouse.containsMouse ? half.modelData.textColor : "#BDBDBD"
        }
      }
      MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pick.picked(half.modelData.side)
      }
    }
  }
}
