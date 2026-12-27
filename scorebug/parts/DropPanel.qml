import QtQuick
import qs.Commons

// What opens under the strip, or over it along the bottom of the screen.
Rectangle {
  id: panel

  required property var bug
  required property real bodyH
  property bool shown: false
  readonly property real pad: bug.px(8)
  // The most the body can be tall on this screen.
  readonly property real room: bug.heightRoom - bug.foot - bug.panelGap - 2 * pad

  visible: opacity > 0
  opacity: shown ? 1 : 0
  x: bug.centeredX(width)
  y: bug.low ? bug.stripH - bug.foot - bug.panelGap - height : bug.foot + bug.panelGap
  height: bodyH + 2 * pad
  radius: bug.px(8)
  color: Qt.rgba(0.078, 0.078, 0.078, 0.97)
  Behavior on opacity { NumberAnimation { duration: Style.duration(panel.shown ? 180 : 120) } }

  // Never through to what's under it.
  MouseArea { anchors.fill: parent }
}
