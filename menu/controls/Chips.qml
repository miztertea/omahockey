import QtQuick
import qs.Commons
import qs.Commons as Commons

// Settings that are each on or off, by their keys, side by side: click one to
// switch it.
Grid {
  id: chips

  required property SettingsPage page
  required property var icons           // by key
  signal toggled(string key, bool on)

  width: parent.width
  columns: 3
  spacing: Style.space(8)

  Repeater {
    model: Object.keys(chips.icons)
    delegate: Tile {
      id: chip
      required property string modelData
      on: chips.page.config[modelData]
      width: (chips.width - (chips.columns - 1) * chips.spacing) / chips.columns; height: Style.space(62)
      onClicked: { const next = !on; chips.page.changed({ [modelData]: next }); chips.toggled(modelData, next) }

      Column {
        anchors.centerIn: parent
        spacing: Style.space(4)
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          text: chips.icons[chip.modelData]
          color: chip.on ? Commons.Color.accent : Commons.Color.popups.text
          font.pixelSize: Style.font.display
          muted: !chip.on
        }
        Label {
          anchors.horizontalCenter: parent.horizontalCenter
          text: chips.page.strings.t("option." + chip.modelData)
          font.pixelSize: Style.font.bodySmall
          muted: !chip.on
        }
      }
      Label {
        anchors { right: parent.right; top: parent.top; margins: Style.space(6) }
        text: chip.on ? "\u{F05E0}" : "\u{F0766}"          // a check in a circle, or the circle
        color: chip.on ? Commons.Color.accent : Commons.Color.popups.text
        muted: !chip.on
      }
    }
  }
}
