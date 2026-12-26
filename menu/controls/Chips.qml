import QtQuick
import qs.Commons
import "../../lib"

// Settings that are each on or off, by their keys: click one to add it, or to
// take it out.
Flow {
  id: chips

  required property SettingsPage page
  required property var keys

  width: parent.width
  spacing: Style.space(8)

  Repeater {
    model: chips.keys
    delegate: Tile {
      id: chip
      required property string modelData
      on: chips.page.config[modelData]
      width: row.width + Style.space(24); height: Style.space(32)
      onClicked: chips.page.changed({ [modelData]: !on })
      Row {
        id: row
        anchors.centerIn: parent
        spacing: Style.space(6)
        Label {
          text: chip.on ? "\u{F012C}" : "\u{F0415}"       // check, plus
          opacity: chip.on ? 1 : 0.55
        }
        Label { text: chips.page.strings.t("option." + chip.modelData); opacity: chip.on ? 1 : 0.55 }
      }
    }
  }
}
