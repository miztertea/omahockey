import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"

// A team's badge to click, that can be on.
TeamBadge {
  id: button

  property bool on: false
  property color accent: Commons.Color.accent
  readonly property bool hovered: mouse.containsMouse || activeFocus
  signal clicked()

  opacity: on || hovered ? 1 : 0.45
  border.color: accent
  border.width: on ? Math.max(2, Style.space(2)) : 0
  activeFocusOnTab: true
  Keys.onSpacePressed: clicked()
  Keys.onReturnPressed: clicked()
  Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
  FocusRing {}
  ClickArea { id: mouse; onClicked: button.clicked() }
}
