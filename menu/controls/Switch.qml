import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A yes-or-no setting.
Item {
  id: line

  property string label: ""
  property bool checked: false
  signal toggled(bool on)

  width: parent.width
  height: Style.space(28)

  Label { text: line.label; anchors.verticalCenter: parent.verticalCenter }
  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: line.toggled(!line.checked)
  }
  ToggleSwitch {
    anchors.right: parent.right
    // Its hover ring reaches past the switch: line up the switch itself.
    anchors.rightMargin: -Math.round((implicitWidth - trackWidth) / 2)
    anchors.verticalCenter: parent.verticalCenter
    foreground: Commons.Color.popups.text
    checked: line.checked
    onToggled: line.toggled(!line.checked)
  }
}
