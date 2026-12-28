import QtQuick
import "../../lib"
import "../parts"

// A few names with one picked, like the menu's: the panel's pages, or the periods.
Rectangle {
  id: segments

  required property var bug
  required property var options         // [{ value, label, icon }, ...]; not all have one
  required property var value
  signal picked(var value)
  readonly property Item current: cells.count
    ? cells.itemAt(options.findIndex(option => option.value === value)) : null
  readonly property real inset: bug.px(3)

  width: row.width + 2 * inset; height: bug.px(34)
  radius: bug.px(3)
  color: Qt.rgba(0, 0, 0, 0.3)
  border { width: 1; color: Qt.rgba(1, 1, 1, 0.14) }

  // It slides only when somebody picks, not as a page opens.
  Timer { id: sliding; interval: 300 }
  Rectangle {
    x: row.x + (segments.current?.x ?? 0); y: segments.inset
    width: segments.current?.width ?? 0; height: parent.height - 2 * segments.inset
    radius: segments.bug.px(2)
    color: Qt.alpha(segments.bug.gold, 0.2)
    border { width: 1; color: segments.bug.gold }
    Behavior on x { enabled: sliding.running; EaseOut { ms: 180 } }
    Behavior on width { enabled: sliding.running; EaseOut { ms: 180 } }
  }
  Row {
    id: row
    x: segments.inset
    height: parent.height
    Repeater {
      id: cells
      model: segments.options
      delegate: Item {
        id: cell
        required property var modelData
        width: label.implicitWidth + segments.bug.px(20); height: row.height
        BugText {
          id: label
          bug: segments.bug
          anchors.centerIn: parent
          text: (cell.modelData.icon ? cell.modelData.icon + "  " : "") + cell.modelData.label
          size: 20
          color: cell.modelData.value === segments.value || mouse.containsMouse ? "#FFFFFF" : "#B0B0B0"
        }
        ClickArea { id: mouse; onClicked: { sliding.restart(); segments.picked(cell.modelData.value) } }
      }
    }
  }
}
