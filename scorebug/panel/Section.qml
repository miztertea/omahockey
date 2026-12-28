import QtQuick
import "../parts"

// A titled part of a page, on a card, like the menu's.
Rectangle {
  id: section

  required property var bug
  property string title: ""
  property string note: ""              // quieter, at the far end
  default property alias content: parts.data
  readonly property real inset: bug.px(10)

  width: parent?.width ?? 0
  height: parts.y + parts.height + inset
  radius: bug.px(3)
  color: Qt.rgba(1, 1, 1, 0.045)
  border { width: 1; color: Qt.rgba(1, 1, 1, 0.1) }

  Rectangle {
    y: heading.y + section.bug.px(3)
    width: section.bug.px(3); height: heading.height - section.bug.px(6)
    color: section.bug.gold
  }
  BugText {
    id: heading
    bug: section.bug
    x: section.inset; y: section.bug.px(5)
    height: section.bug.px(24)
    verticalAlignment: Text.AlignVCenter
    text: section.title
    size: 19
    color: section.bug.gold
  }
  BugText {
    bug: section.bug
    anchors { right: parent.right; rightMargin: section.inset; verticalCenter: heading.verticalCenter }
    text: section.note
    size: 17
    bold: false
    color: "#B0B0B0"
  }
  Column {
    id: parts
    x: section.inset; y: heading.y + heading.height + section.bug.px(5)
    width: parent.width - 2 * section.inset
    spacing: section.bug.px(6)
  }
}
