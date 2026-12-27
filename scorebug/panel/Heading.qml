import QtQuick
import "../parts"

// What the part of a page under it is about.
Item {
  id: heading

  required property var bug
  property alias text: label.text
  property alias note: aside.text       // quieter, at the end of the line

  width: parent?.width ?? 0; height: bug.px(24)
  BugText {
    id: label
    bug: heading.bug
    anchors.verticalCenter: parent.verticalCenter
    size: 18
    color: heading.bug.gold
  }
  Rectangle {
    anchors {
      left: label.right; leftMargin: heading.bug.px(10)
      right: aside.left; rightMargin: aside.text ? heading.bug.px(10) : 0
    }
    anchors.verticalCenter: parent.verticalCenter
    height: 1
    color: Qt.rgba(1, 1, 1, 0.12)
  }
  BugText {
    id: aside
    bug: heading.bug
    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
    size: 17
    bold: false
    color: "#9A9A9A"
  }
}
