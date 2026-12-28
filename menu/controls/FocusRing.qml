import QtQuick
import qs.Commons
import qs.Commons as Commons

// Where the keyboard is, on something that has a frame or colors of its own.
Rectangle {
  z: 1
  anchors.fill: parent
  visible: parent.activeFocus
  radius: Style.cornerRadius
  color: "transparent"
  border { width: Style.space(3); color: Commons.Color.popups.text }
}
