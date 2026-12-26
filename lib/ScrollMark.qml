import QtQuick
import QtQuick.Controls

// Where in a list or a page this is: ScrollBar.vertical in either.
ScrollBar {
  id: mark

  property color color

  padding: 0
  background: null
  contentItem: Rectangle {
    radius: width / 2
    color: mark.color
    visible: mark.size < 1
  }
}
