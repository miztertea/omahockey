import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib"

// One of the settings that's on or off, by its key, or one with two answers.
Item {
  id: option

  required property var page             // a SettingsPage, or see HookBox.qml
  required property string key
  property var values: [false, true]    // what off and on are saved as
  readonly property bool on: page.config[key] === values[1]
  function toggle() { page.changed({ [key]: values[on ? 0 : 1] }) }

  width: parent.width
  height: Style.space(28)
  activeFocusOnTab: true
  Keys.onSpacePressed: toggle()
  Keys.onReturnPressed: toggle()

  Label {
    text: option.page.strings.t("option." + option.key)
    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
  }
  ClickArea { onClicked: option.toggle() }
  ToggleSwitch {
    anchors.right: parent.right
    // Its hover ring reaches past the switch: line up the switch itself.
    anchors.rightMargin: -Math.round((implicitWidth - trackWidth) / 2)
    anchors.verticalCenter: parent.verticalCenter
    foreground: Commons.Color.popups.text
    checked: option.on
    FocusRing { visible: option.activeFocus }
    onToggled: option.toggle()
  }
}
