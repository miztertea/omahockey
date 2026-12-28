import QtQuick
import qs.Commons
import qs.Commons as Commons

// A bar that picks everybody under it, or nobody if they all were: checked once
// they're all on.
Tile {
  id: bar

  required property var strings
  property alias title: name.text

  height: Style.space(36)
  Label {
    id: name
    x: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    font { pixelSize: Style.font.title; bold: true }
  }
  Row {
    anchors { right: parent.right; rightMargin: Style.space(12); verticalCenter: parent.verticalCenter }
    spacing: Style.space(8)
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: bar.strings.t("teams.all")
      font.bold: true
      muted: !bar.on && !bar.hovered
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: bar.on ? "\u{F05E0}" : "\u{F0766}"           // a check in a circle, or the circle
      color: bar.on ? Commons.Color.accent : Commons.Color.popups.text
      font.pixelSize: Style.font.iconLarge
      muted: !bar.on && !bar.hovered
    }
  }
}
