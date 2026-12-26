import QtQuick
import Quickshell
import ".."

// Tonight's games, as mini scorebugs.
DropPanel {
  id: panel

  width: Math.max(bug.stripItem.width, bug.px(440))
  rowH: bug.px(34)
  gap: bug.px(4)
  // A game that changes keeps its row.
  model: ScriptModel { values: panel.bug.board; objectProp: "id" }
  delegate: MiniBug {
    required property var modelData
    width: panel.rowW
    unit: panel.bug.unit
    entry: modelData
    strings: panel.bug.strings
    logoFor: panel.bug.logoFor
    now: panel.bug.now
    selected: panel.bug.shownId === modelData.id
    onClicked: panel.bug.picked(modelData.id)
  }
}
