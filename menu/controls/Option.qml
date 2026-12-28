import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib"

// One of the settings that's on or off, by its key, or one with two answers. What
// isn't a setting of its own says whether it's on, and saves it when flipped.
Item {
  id: option

  required property SettingsPage page
  required property string key
  property var values: [false, true]    // what off and on are saved as
  property bool on: page.config[key] === values[1]
  signal flipped(var value)
  onFlipped: value => { if (key in page.config) page.changed({ [key]: value }) }
  function toggle() { flipped(values[on ? 0 : 1]) }

  width: parent.width
  height: Style.space(28)
  activeFocusOnTab: true
  Keys.onSpacePressed: toggle()
  Keys.onReturnPressed: toggle()

  Label { text: option.page.strings.t("option." + option.key); anchors.verticalCenter: parent.verticalCenter }
  ClickArea { onClicked: option.toggle() }
  ToggleSwitch {
    anchors.right: parent.right
    // Its hover ring reaches past the switch: line up the switch itself.
    anchors.rightMargin: -Math.round((implicitWidth - trackWidth) / 2)
    anchors.verticalCenter: parent.verticalCenter
    foreground: Commons.Color.popups.text
    checked: option.on
    hasCursor: option.activeFocus
    onToggled: option.toggle()
  }
}
