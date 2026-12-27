import QtQuick
import qs.Commons
import qs.Commons as Commons

// What belongs together, on a surface of its own.
Rectangle {
  radius: Style.cornerRadius
  color: Util.alpha(Commons.Color.popups.text, 0.045)
  border.width: 1
  border.color: Util.alpha(Commons.Color.popups.text, 0.1)
}
