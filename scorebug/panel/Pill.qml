import QtQuick
import "../parts"

// A button on the panel.
Rectangle {
  id: pill

  required property var bug
  property alias text: label.text
  property bool on: true
  signal clicked()

  width: label.implicitWidth + bug.px(24); height: bug.px(30)
  radius: height / 2
  color: Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.22 : on ? 0.12 : 0)
  border.color: Qt.rgba(1, 1, 1, 0.2)
  border.width: on ? 0 : 1

  BugText {
    id: label
    bug: pill.bug
    anchors.centerIn: parent
    size: 19
    color: pill.on ? "#FFFFFF" : "#9A9A9A"
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: pill.clicked()
  }
}
