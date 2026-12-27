import QtQuick
import QtQuick.Controls

// Where in a list or a page this is: ScrollBar.vertical in either. There's more
// of it to take hold of than it shows.
ScrollBar {
  id: mark

  property color color
  property real thickness: 4

  width: Math.max(10, 3 * thickness)
  padding: 0
  minimumSize: 0.1
  visible: size < 1
  background: null
  contentItem: Item {
    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      width: Math.max(2, mark.thickness * (mark.hovered || mark.pressed ? 2 : 1)); height: parent.height
      radius: width / 2
      color: mark.hovered || mark.pressed ? Qt.lighter(mark.color, 1.4) : mark.color
    }
  }
}
