import QtQuick
import qs.Commons
import qs.Commons as Commons

// A piece of the user's own screen, wallpaper and all, to show on it what a
// setting does.
Rectangle {
  id: stage

  default property alias content: things.data

  width: parent.width
  color: Qt.darker(Commons.Color.accent, 3)
  clip: true

  Image {
    anchors.fill: parent
    source: Util.fileUrl(Commons.Color.stateHome + "/omarchy/current/background")
    // The link stays the same from one wallpaper to the next.
    cache: false
    asynchronous: true
    sourceSize.width: Math.ceil(width)
    fillMode: Image.PreserveAspectCrop
  }
  Item { id: things; anchors.fill: parent }
  Rectangle {
    anchors.fill: parent
    color: "transparent"
    border.color: Util.alpha(Commons.Color.popups.text, 0.2)
  }
}
