import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"

// Something to click that can be on. It gives a little when pressed.
Rectangle {
  id: tile

  property bool on: false
  readonly property bool hovered: mouse.containsMouse
  signal clicked()

  radius: Style.cornerRadius
  color: on ? Util.alpha(Commons.Color.accent, hovered ? 0.36 : 0.3)
    : Util.alpha(Commons.Color.popups.text, hovered ? 0.12 : 0.06)
  scale: mouse.pressed ? 0.96 : 1
  Behavior on color { ColorAnimation { duration: Style.duration(120) } }
  Behavior on scale { EaseOut { ms: 100 } }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: tile.clicked()
  }
}
