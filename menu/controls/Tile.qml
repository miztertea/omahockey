import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"

// Something to click that can be on. It gives a little when pressed.
Rectangle {
  id: tile

  property bool on: false
  property color accent: Commons.Color.accent
  readonly property bool hovered: mouse.containsMouse
  property alias area: mouse
  signal clicked()

  radius: Style.cornerRadius
  activeFocusOnTab: true
  Keys.onSpacePressed: clicked()
  Keys.onReturnPressed: clicked()
  border.width: activeFocus ? 2 : 1
  border.color: on || activeFocus ? tile.accent : Util.alpha(Commons.Color.popups.text, hovered ? 0.3 : 0.12)
  color: on ? Util.alpha(tile.accent, hovered ? 0.36 : 0.3)
    : Util.alpha(Commons.Color.popups.text, hovered ? 0.12 : 0.06)
  scale: mouse.pressed ? 0.96 : 1
  Behavior on color { ColorAnimation { duration: Style.duration(120) } }
  Behavior on scale { EaseOut { ms: 100 } }

  ClickArea { id: mouse; onClicked: tile.clicked() }
}
