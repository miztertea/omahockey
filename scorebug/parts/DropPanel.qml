import QtQuick
import qs.Commons

// What opens under the strip, or over it along the bottom of the screen.
Rectangle {
  id: panel

  required property var bug
  required property real bodyH
  property bool shown: false
  readonly property real pad: bug.px(8)
  // Its place by the strip, and the most the body can be tall there.
  readonly property real dockX: bug.centeredX(width)
  readonly property real dockY: bug.low ? bug.stripH - bug.foot - bug.panelGap - height : bug.foot + bug.panelGap
  readonly property real dockRoom: bug.heightRoom - bug.foot - bug.panelGap - 2 * pad

  property real room: dockRoom

  visible: opacity > 0
  opacity: shown ? 1 : 0
  x: dockX; y: dockY
  height: bodyH + 2 * pad
  radius: bug.px(8)
  color: Qt.rgba(0.078, 0.078, 0.078, 0.97)
  Behavior on opacity { NumberAnimation { duration: Style.duration(panel.shown ? 180 : 120) } }

  // Never through to what's under it.
  MouseArea { anchors.fill: parent }
}
