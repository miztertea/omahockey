import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib/Hotkeys.js" as Hotkeys

// A hotkey, as the keys to press.
Row {
  id: caps

  required property string keys

  spacing: Style.space(5)
  Repeater {
    model: Hotkeys.names(caps.keys)
    delegate: Rectangle {
      id: cap
      required property string modelData
      width: Math.max(height, name.implicitWidth + Style.space(14)); height: Style.space(26)
      radius: Math.max(Style.space(3), Math.min(Style.cornerRadius, Style.space(6)))
      // The side of the key, under its top.
      color: Util.alpha(Commons.Color.popups.text, 0.38)
      Rectangle {
        width: parent.width; height: parent.height - Style.space(3)
        radius: parent.radius
        color: Util.mix(Commons.Color.popups.background, Commons.Color.popups.text, 0.17)
        border.color: Util.alpha(Commons.Color.popups.text, 0.38)
        Label { id: name; anchors.centerIn: parent; text: cap.modelData; font.bold: true }
      }
    }
  }
}
