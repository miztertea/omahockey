import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"

// How much there is of each, along a bar, and which is which under it.
Column {
  id: breakdown

  required property var parts           // [{ label, amount, text, color }, ...]
  required property real whole          // what the bar stands for

  width: parent.width
  spacing: Style.space(8)

  Rectangle {
    id: bar
    width: parent.width; height: Style.space(10)
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.popups.text, 0.1)
    clip: true
    Row {
      Repeater {
        model: breakdown.parts.length
        delegate: Rectangle {
          required property int index
          readonly property var part: breakdown.parts[index] ?? { amount: 0, color: "transparent" }
          readonly property real share: part.amount / Math.max(1, breakdown.whole)
          width: share > 0 ? Math.max(Style.space(2), Math.round(bar.width * share)) : 0
          height: bar.height
          color: part.color
          Behavior on width { EaseOut {} }
        }
      }
    }
  }
  Grid {
    width: parent.width
    columns: 4
    rowSpacing: Style.space(6)
    Repeater {
      model: breakdown.parts
      delegate: Row {
        id: part
        required property var modelData
        width: breakdown.width / 4
        spacing: Style.space(6)
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(8); height: width
          radius: Math.min(Style.cornerRadius, width / 2)
          color: part.modelData.color
        }
        Label { text: part.modelData.label; font.pixelSize: Style.font.bodySmall; muted: true }
        Label { text: part.modelData.text; font.pixelSize: Style.font.bodySmall }
      }
    }
  }
}
