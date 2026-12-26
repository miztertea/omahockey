import QtQuick
import QtQuick.Controls
import qs.Commons
import "../../lib"

// A list that opens under the strip, or over it along the bottom of the screen.
Rectangle {
  id: panel

  required property var bug
  property bool shown: false
  signal clicked()

  property var model: []
  property alias delegate: list.delegate
  required property real rowH
  property real gap: 0
  readonly property real pad: bug.px(8)
  property real sidePad: pad
  // What's left of a row beside the scroll mark.
  readonly property real rowW: list.width - (list.count > rows ? bug.px(12) : 0)
  // As many as there's room for on this screen, ten at most. One at least, to
  // say there's nothing.
  readonly property int rows: {
    const free = bug.heightRoom - bug.foot - bug.panelGap - 2 * pad
    return Math.max(1, Math.min(list.count, 10, Math.max(2, Math.floor((free + gap) / (rowH + gap)))))
  }

  visible: opacity > 0
  opacity: shown ? 1 : 0
  x: bug.centeredX(width)
  y: bug.low ? bug.stripH - bug.foot - bug.panelGap - height : bug.foot + bug.panelGap
  height: list.height + 2 * pad
  radius: bug.px(8)
  color: Qt.rgba(0.078, 0.078, 0.078, 0.97)
  Behavior on opacity { NumberAnimation { duration: Style.duration(panel.shown ? 180 : 120) } }

  // Never through to what's under it.
  MouseArea { anchors.fill: parent; onClicked: panel.clicked() }

  ListView {
    id: list
    x: panel.sidePad; y: panel.pad
    width: panel.width - 2 * x
    height: panel.rows * (panel.rowH + spacing) - spacing
    spacing: panel.gap
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    // Nothing to keep up to date while it's closed.
    model: panel.visible ? panel.model : null
    ScrollBar.vertical: ScrollMark { width: Math.max(2, panel.bug.px(4)); color: "#6A6A6A" }
  }
}
