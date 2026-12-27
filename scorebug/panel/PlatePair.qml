import QtQuick
import "../parts"

// A note for each side, on plates of the same width. Gone when both are empty.
Row {
  id: pair

  required property var bug
  property string label: ""             // in gold, ahead of both
  property string away: ""
  property string home: ""

  spacing: bug.px(8)
  visible: away !== "" || home !== ""

  component Plate: Rectangle {
    id: plate
    property string text: ""
    property bool mirrored: false
    width: (pair.width - pair.spacing) / 2; height: pair.bug.px(28)
    radius: pair.bug.px(6)
    color: Qt.rgba(1, 1, 1, 0.06)
    Row {
      x: plate.mirrored ? parent.width - width - pair.bug.px(10) : pair.bug.px(10)
      anchors.verticalCenter: parent.verticalCenter
      layoutDirection: plate.mirrored ? Qt.RightToLeft : Qt.LeftToRight
      spacing: pair.bug.px(8)
      visible: plate.text !== ""
      BugText { id: name; bug: pair.bug; visible: text !== ""; text: pair.label; size: 18; color: pair.bug.gold }
      BugText {
        bug: pair.bug
        width: Math.min(implicitWidth, plate.width - pair.bug.px(20) - (name.visible ? name.width + parent.spacing : 0))
        elide: Text.ElideRight
        text: plate.text
        size: 18
        color: "#FFFFFF"
      }
    }
  }
  Plate { text: pair.away }
  Plate { text: pair.home; mirrored: true }
}
