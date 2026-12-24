import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A yes-or-no setting.
Item {
  id: line
  property string label: ""
  property string key: ""
  // The page it's on, which has the config and passes on changes.
  required property var page
  function flip() { var v = {}; v[key] = !page.config[key]; page.changed(v) }
  width: parent.width
  height: Style.space(28)
  Text {
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    text: line.label
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: line.flip() }
  ToggleSwitch {
    anchors.right: parent.right
    // Its hover ring reaches past the switch: line up the switch itself.
    anchors.rightMargin: -Math.round((implicitWidth - trackWidth) / 2)
    anchors.verticalCenter: parent.verticalCenter
    foreground: Commons.Color.popups.text
    checked: line.page.config[line.key] === true
    onToggled: line.flip()
  }
}
