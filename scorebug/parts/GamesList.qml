import QtQuick
import ".."

// Tonight's games, as mini scorebugs.
DropPanel {
  id: panel

  width: Math.max(bug.stripItem.width, bug.px(440))
  height: list.height + 2 * pad

  ListView {
    id: list
    readonly property real rowH: panel.bug.px(34)
    readonly property int rows: panel.rowsFor(count, rowH, spacing)
    readonly property bool scrolls: count > rows
    x: panel.pad; y: panel.pad
    width: panel.width - 2 * panel.pad
    height: rows * rowH + Math.max(0, rows - 1) * spacing
    spacing: panel.bug.px(4)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: panel.bug.board
    delegate: MiniBug {
      required property var modelData
      width: list.width - (list.scrolls ? panel.bug.px(12) : 0)
      unit: panel.bug.unit
      entry: modelData
      strings: panel.bug.strings
      logoFor: panel.bug.logoFor
      now: panel.bug.now
      selected: panel.bug.shownId === modelData.id
      onClicked: panel.bug.picked(modelData.id)
    }
  }
  ScrollMark { bug: panel.bug; view: list; visible: list.scrolls }
}
