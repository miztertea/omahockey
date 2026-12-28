import QtQuick
import QtQuick.Controls
import Quickshell
import ".."
import "../../lib"

// Tonight's games, as mini scorebugs, ten at most: the rest scroll.
DropPanel {
  id: panel

  width: Math.max(bug.stripItem.width, bug.px(440))
  bodyH: list.height

  ListView {
    id: list
    readonly property real rowH: panel.bug.px(34)
    // One at least, to say there's nothing.
    readonly property int rows: Math.max(1, Math.min(count, 10,
      Math.max(2, Math.floor((panel.room + spacing) / (rowH + spacing)))))

    x: panel.pad; y: panel.pad
    width: panel.width - 2 * x; height: rows * (rowH + spacing) - spacing
    spacing: panel.bug.px(4)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollMark { thickness: panel.bug.px(4); color: "#6A6A6A" }
    // A game that changes keeps its row. Nothing to keep up to date while it's
    // closed.
    model: ScriptModel { values: panel.visible ? panel.bug.board : []; objectProp: "id" }
    delegate: MiniBug {
      required property var modelData
      // Beside the scroll mark.
      width: list.width - (list.count > list.rows ? panel.bug.px(12) : 0)
      unit: panel.bug.unit
      entry: modelData
      strings: panel.bug.strings
      kitFor: panel.bug.kitFor
      now: panel.bug.now
      selected: panel.bug.shownId === modelData.id
      onClicked: panel.bug.picked(modelData.id)
    }
  }
}
