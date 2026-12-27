import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib"

// One of the settings that's on or off, by its key.
Item {
  id: option

  required property SettingsPage page
  required property string key
  function toggle() { page.changed({ [key]: !page.config[key] }) }

  width: parent.width
  height: Style.space(28)

  Label { text: option.page.strings.t("option." + option.key); anchors.verticalCenter: parent.verticalCenter }
  ClickArea { onClicked: option.toggle() }
  ToggleSwitch {
    anchors.right: parent.right
    // Its hover ring reaches past the switch: line up the switch itself.
    anchors.rightMargin: -Math.round((implicitWidth - trackWidth) / 2)
    anchors.verticalCenter: parent.verticalCenter
    foreground: Commons.Color.popups.text
    checked: option.page.config[option.key]
    onToggled: option.toggle()
  }
}
