import QtQuick
import Quickshell
import ".."

// Tonight's games, as mini scorebugs.
DropPanel {
  id: panel

  width: Math.max(bug.stripItem.width, bug.px(440))
  bodyH: list.height

  RowList {
    id: list
    bug: panel.bug
    x: panel.pad; y: panel.pad
    width: panel.width - 2 * x
    room: panel.room
    rowH: bug.px(34)
    spacing: bug.px(4)
    // A game that changes keeps its row. Nothing to keep up to date while it's
    // closed.
    model: ScriptModel { values: panel.visible ? panel.bug.board : []; objectProp: "id" }
    delegate: MiniBug {
      required property var modelData
      width: list.rowW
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
