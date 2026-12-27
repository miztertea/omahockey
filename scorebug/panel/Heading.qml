import QtQuick
import "../parts"

// What the part of a page under it is about.
Item {
  id: heading

  required property var bug
  property alias text: label.text

  width: parent?.width ?? 0; height: bug.px(24)
  BugText {
    id: label
    bug: heading.bug
    anchors.verticalCenter: parent.verticalCenter
    size: 18
    color: heading.bug.gold
  }
  Rectangle {
    anchors { left: label.right; leftMargin: heading.bug.px(10); right: parent.right }
    anchors.verticalCenter: parent.verticalCenter
    height: 1
    color: Qt.rgba(1, 1, 1, 0.12)
  }
}
