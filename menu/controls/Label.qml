import QtQuick
import qs.Commons
import qs.Commons as Commons

// Text in the theme's colors, and Omarchy's size. Muted for what's less important,
// but never under 4.5:1 against the background in any of Omarchy's themes.
Text {
  property bool muted: false

  opacity: muted ? 0.85 : 1
  textFormat: Text.PlainText
  color: Commons.Color.popups.text
  font.family: Style.font.family
  font.pixelSize: Style.font.body
}
