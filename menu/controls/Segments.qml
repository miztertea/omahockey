import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"

// A few answers with one picked: a mark slides over to it. On a track, or with
// line, underneath as for tabs.
Item {
  id: segments

  property var options: []              // [{ value, label }, ...]
  property string value: ""
  property bool line: false
  property bool stretch: false          // as wide as it's given
  signal picked(string value)

  readonly property int index: options.findIndex(option => option.value === value)
  readonly property Item current: index < cells.count ? cells.itemAt(index) : null
  readonly property int inset: line ? 0 : Style.space(3)

  implicitWidth: row.width + 2 * inset
  implicitHeight: Style.space(32)
  activeFocusOnTab: true
  Keys.onPressed: event => {
    const step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1 }[Util.readingKey(event)]
    const next = step && options[index + step]
    if (!next) return
    event.accepted = true
    pick(next.value)
  }

  // It slides only when somebody picks, not as a page opens.
  function pick(value) { sliding.restart(); picked(value) }
  Timer { id: sliding; interval: 300 }

  Rectangle {
    visible: !segments.line
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.popups.text, 0.06)
    border.width: segments.activeFocus ? 1 : 0
    border.color: Commons.Color.accent
  }
  Rectangle {
    x: row.x + (segments.current?.x ?? 0)
    y: segments.line ? parent.height - height : segments.inset
    width: segments.current?.width ?? 0
    height: segments.line ? Math.max(2, Style.space(2)) : parent.height - 2 * segments.inset
    radius: segments.line ? 0 : Math.max(0, Style.cornerRadius - segments.inset)
    color: segments.line ? Commons.Color.accent : Util.alpha(Commons.Color.accent, 0.3)
    Behavior on x { enabled: sliding.running; EaseOut { ms: 180 } }
    Behavior on width { enabled: sliding.running; EaseOut { ms: 180 } }
  }
  Row {
    id: row
    x: segments.inset
    height: parent.height
    Repeater {
      id: cells
      // By number, so that a label can change without starting over.
      model: segments.options.length
      delegate: Item {
        id: cell
        required property int index
        readonly property var option: segments.options[index] ?? { value: "", label: "" }
        width: segments.stretch ? (segments.width - 2 * segments.inset) / cells.count
          : label.implicitWidth + Style.space(22)
        height: row.height
        Label {
          id: label
          anchors.centerIn: parent
          text: cell.option.label
          opacity: cell.option.value === segments.value ? 1 : mouse.containsMouse ? 0.85 : 0.55
          Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
        }
        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: segments.pick(cell.option.value)
        }
      }
    }
  }
}
