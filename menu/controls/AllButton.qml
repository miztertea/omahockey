import QtQuick
import qs.Commons

// Every team there is, or in a division: lit when they're all on.
Tile {
  id: button

  required property var strings

  width: Style.space(48); height: Style.space(22)
  Label {
    anchors.centerIn: parent
    text: button.strings.t("teams.all")
    font { pixelSize: Style.font.caption; bold: true }
    muted: !button.on
  }
}
