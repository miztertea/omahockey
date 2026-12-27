import QtQuick
import qs.Commons
import "../parts"

// A video in the panel. Without what it takes to play one here it opens in the
// browser instead, and if this one won't play, there's a button for that.
Rectangle {
  id: frame

  required property var bug
  required property string video        // the league's number for it
  property real room: Infinity
  // The league's own player for it, which any browser can open.
  readonly property string address:
    "https://players.brightcove.net/6415718365001/default_default/index.html?videoId=" + video
  property string trouble: ""           // "failed" or "elsewhere"

  function openElsewhere() {
    Util.execArgv(["xdg-open", address])
    trouble = "elsewhere"
  }

  width: parent?.width ?? 0
  height: Math.round(Math.min(width * 9 / 16, room))
  radius: bug.px(4)
  color: "#000000"

  // By its file, as that needs Qt's multimedia, which may not be there.
  Loader {
    id: player
    anchors.fill: parent
    active: !frame.trouble
    Component.onCompleted: setSource("Player.qml", { bug: frame.bug, address: frame.address })
    onStatusChanged: if (status === Loader.Error) frame.openElsewhere()
  }
  Connections {
    target: player.item
    function onMissing() { frame.openElsewhere() }
    function onFailed() { frame.trouble = "failed" }
  }

  Column {
    anchors.centerIn: parent
    visible: frame.trouble !== ""
    spacing: frame.bug.px(10)
    BugText {
      bug: frame.bug
      anchors.horizontalCenter: parent.horizontalCenter
      text: frame.trouble ? frame.bug.strings.t("clip." + frame.trouble) : ""
      size: 20
      color: "#9A9A9A"
    }
    Pill {
      bug: frame.bug
      anchors.horizontalCenter: parent.horizontalCenter
      text: frame.bug.strings.t("openInBrowser")
      onClicked: frame.openElsewhere()
    }
  }
}
