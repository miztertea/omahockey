import QtQuick
import "../../lib"

// A line to click or drag along, for the place in a video and how loud it is.
Item {
  id: slide

  required property var bug
  property real unit: 1                 // against its size on the panel
  property real value: 0                // 0 to 1
  readonly property alias hovered: mouse.containsMouse
  signal picked(real value)

  height: bug.px(28 * unit)

  Rectangle {
    id: line
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width; height: slide.bug.px((mouse.containsMouse ? 6 : 4) * slide.unit); radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.3)
    Rectangle { width: parent.width * slide.value; height: parent.height; radius: parent.radius; color: slide.bug.gold }
  }
  Rectangle {
    x: slide.width * slide.value - width / 2
    anchors.verticalCenter: parent.verticalCenter
    width: slide.bug.px((mouse.containsMouse ? 16 : 12) * slide.unit); height: width; radius: width / 2
    color: "#FFFFFF"
  }
  ClickArea {
    id: mouse
    function go(x) { slide.picked(Math.max(0, Math.min(1, x / slide.width))) }
    onPressed: event => go(event.x)
    onPositionChanged: event => { if (pressed) go(event.x) }
  }
}
