import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A setting with a few answers.
Item {
  id: choice
  property string label: ""
  property string value: ""
  property var options: []
  signal picked(string value)
  width: parent.width
  height: chips.implicitHeight
  Text {
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: choice.label
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  ButtonGroup {
    id: chips
    anchors.right: parent.right
    spacing: Style.space(4)
    foreground: Commons.Color.popups.text
    // The hover color, unseen: from a solid one, the fade to it would flash.
    background: Util.alpha(Style.hoverFillFor(foreground, accent), 0)
    options: choice.options
    value: choice.value
    onChanged: function(v) { choice.picked(v) }
  }
}
