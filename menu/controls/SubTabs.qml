import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The pages within a tab: words on a line, with a mark under the one that's
// open.
Item {
  id: tabs

  property var options: []              // [{ value, label }, ...]
  property string value: ""
  signal picked(string value)

  width: parent.width
  height: words.height

  Divider { anchors.bottom: parent.bottom }
  Row {
    id: words
    Repeater {
      model: tabs.options
      delegate: Button {
        id: tab
        required property var modelData
        readonly property bool on: modelData.value === tabs.value
        text: modelData.label
        foreground: on ? Commons.Color.accent : Commons.Color.popups.text
        // The hover color, unseen, as in Buttons.
        background: Util.alpha(Style.hoverFillFor(foreground, accent), 0)
        onClicked: tabs.picked(modelData.value)
        Rectangle {
          anchors.bottom: parent.bottom
          width: parent.width; height: Math.max(2, Style.space(2))
          color: Commons.Color.accent
          visible: tab.on
        }
      }
    }
  }
}
