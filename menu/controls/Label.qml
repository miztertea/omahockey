import QtQuick
import qs.Commons
import qs.Commons as Commons

// Text in the theme's colors, and Omarchy's size.
Text {
  textFormat: Text.PlainText
  color: Commons.Color.popups.text
  font.family: Style.font.family
  font.pixelSize: Style.font.body
}
