import QtQuick
import qs.Commons

// A list that opens under the strip, or over it along the bottom of the screen.
Rectangle {
  id: panel

  required property var bug
  property bool shown: false
  signal clicked()
  readonly property real pad: bug.px(8)

  visible: opacity > 0
  opacity: shown ? 1 : 0
  x: bug.centeredX(width)
  y: bug.low ? bug.stripH - bug.foot - bug.panelGap - height : bug.foot + bug.panelGap
  radius: bug.px(8)
  color: Qt.rgba(0.078, 0.078, 0.078, 0.97)
  Behavior on opacity { NumberAnimation { duration: Style.duration(panel.shown ? 180 : 120) } }

  // Rows there's room for on this screen, ten at most.
  function rowsFor(count, rowH, gap) {
    const free = bug.heightRoom - bug.foot - bug.panelGap - 2 * pad
    return Math.min(count, 10, Math.max(2, Math.floor((free + gap) / (rowH + gap))))
  }

  // Never through to what's under it.
  MouseArea { anchors.fill: parent; onClicked: panel.clicked() }
}
