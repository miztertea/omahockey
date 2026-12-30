import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib"
import "../../lib/Roam.js" as Roam

// A few answers with one picked: a mark slides over to it.
Item {
  id: segments

  property var options: []              // [{ value, label, icon, key }, ...]; the last two if there are any
  property string value: ""
  property color accent: Commons.Color.accent
  property bool stretch: false          // as wide as it's given
  signal picked(string value)

  readonly property int index: options.findIndex(option => option.value === value)
  readonly property Item current: index < cells.count ? cells.itemAt(index) : null
  readonly property int inset: Style.space(3)
  // What each needs when they share the width.
  readonly property real widest: {
    let most = 0
    for (let i = 0; i < cells.count; i++) most = Math.max(most, cells.itemAt(i)?.implicitWidth ?? 0)
    return most
  }

  implicitWidth: row.width + 2 * inset
  implicitHeight: Style.space(32)
  activeFocusOnTab: true
  Keys.onPressed: event => {
    const step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1 }[Roam.arrow(event)]
    const next = step && options[index + step]
    if (!next) return
    event.accepted = true
    pick(next.value)
  }

  // It slides only when somebody picks, not as a page opens.
  function pick(value) { sliding.restart(); picked(value) }
  Timer { id: sliding; interval: 300 }

  Rectangle {
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.popups.text, 0.06)
    border.width: 1
    border.color: Util.alpha(Commons.Color.popups.text, 0.12)
  }
  FocusRing {}
  Rectangle {
    visible: segments.current !== null
    x: row.x + (segments.current?.x ?? 0)
    y: segments.inset
    width: segments.current?.width ?? 0
    height: parent.height - 2 * segments.inset
    radius: Math.max(0, Style.cornerRadius - segments.inset)
    color: Util.alpha(segments.accent, 0.3)
    border.color: segments.accent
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
        readonly property bool on: option.value === segments.value
        implicitWidth: label.implicitWidth + Style.space(segments.stretch ? 10 : 22)
        width: segments.stretch ? (segments.width - 2 * segments.inset) / cells.count : implicitWidth
        height: row.height
        Label {
          id: label
          anchors.centerIn: parent
          width: segments.stretch ? parent.width - Style.space(6) : implicitWidth
          horizontalAlignment: Text.AlignHCenter
          fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8
          elide: Text.ElideRight
          text: (cell.option.icon ? cell.option.icon + "  " : "") + cell.option.label
          muted: !cell.on && !mouse.containsMouse
          Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
        }
        ClickArea { id: mouse; onClicked: segments.pick(cell.option.value) }
        PanelToolTip { visible: text !== "" && mouse.containsMouse; text: cell.option.key ?? "" }
      }
    }
  }
}
