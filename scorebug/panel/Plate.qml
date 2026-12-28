import QtQuick
import "../parts"

// A note, after its label in gold. It takes more lines if it's allowed to.
Rectangle {
  id: plate

  required property var bug
  property string label: ""
  property string text: ""
  property bool mirrored: false
  property int lines: 1

  height: Math.max(bug.px(28), words.height + bug.px(10))
  radius: bug.px(3)
  color: Qt.rgba(1, 1, 1, 0.06)

  Row {
    x: plate.mirrored ? parent.width - width - plate.bug.px(10) : plate.bug.px(10)
    anchors.verticalCenter: parent.verticalCenter
    layoutDirection: plate.mirrored ? Qt.RightToLeft : Qt.LeftToRight
    spacing: plate.bug.px(8)
    visible: plate.text !== ""
    BugText { id: name; bug: plate.bug; visible: text !== ""; text: plate.label; size: 18; color: plate.bug.gold }
    BugText {
      id: words
      bug: plate.bug
      width: Math.min(implicitWidth, plate.width - plate.bug.px(20) - (name.visible ? name.width + parent.spacing : 0))
      elide: Text.ElideRight
      wrapMode: plate.lines > 1 ? Text.WordWrap : Text.NoWrap
      maximumLineCount: plate.lines
      text: plate.text
      size: 18
      color: "#FFFFFF"
    }
  }
}
