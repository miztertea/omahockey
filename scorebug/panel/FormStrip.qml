import QtQuick
import "../parts"

// How a team's last games went, the latest nearest the middle of the panel.
Row {
  id: strip

  required property var bug
  required property var results         // "W", "L" or "O", the oldest first
  property bool mirrored: false

  spacing: bug.px(3)
  layoutDirection: mirrored ? Qt.RightToLeft : Qt.LeftToRight
  Repeater {
    model: strip.results
    delegate: Rectangle {
      required property string modelData
      width: strip.bug.px(22); height: strip.bug.px(24)
      radius: strip.bug.px(3)
      color: ({ W: "#2C9A5B", L: "#5A2A2E", O: "#8A6A1F" })[modelData]
      BugText {
        bug: strip.bug
        anchors.centerIn: parent
        text: strip.bug.strings.t("form." + parent.modelData)
        size: 17
        color: "#FFFFFF"
      }
    }
  }
}
