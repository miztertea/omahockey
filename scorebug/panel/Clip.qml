import QtQuick
import "../parts"

// A video in the panel. The player itself is only loaded for one, and is a file
// of its own so that a computer without Qt's multimedia loses nothing else.
Rectangle {
  id: frame

  required property var bug
  required property string video        // the league's number for it
  property real room: Infinity

  width: parent?.width ?? 0
  height: Math.round(Math.min(width * 9 / 16, room))
  radius: bug.px(4)
  color: "#000000"

  Loader {
    id: player
    anchors.fill: parent
    Component.onCompleted: setSource("Player.qml", { bug: frame.bug, video: frame.video })
  }
  BugText {
    bug: frame.bug
    anchors.centerIn: parent
    visible: player.status === Loader.Error
    text: frame.bug.strings.t("clip.failed")
    size: 20
    color: "#9A9A9A"
  }
}
