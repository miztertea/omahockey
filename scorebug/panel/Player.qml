import QtQuick
import QtMultimedia
import Quickshell.Io
import "../../lib/Format.js" as Format
import "../parts"

// Plays one of the league's clips. yt-dlp, which comes with Omarchy, finds the
// address of the video.
Item {
  id: player

  required property var bug
  required property string address       // of the page it's on
  signal missing()                      // yt-dlp isn't installed
  signal failed()
  readonly property bool playing: media.playbackState === MediaPlayer.PlayingState
  readonly property bool started: media.position > 0

  Process {
    running: true
    // Through env, which says so with a 127 when it isn't installed.
    command: ["env", "yt-dlp", "--ignore-config", "--no-warnings", "--no-playlist", "--socket-timeout", "9",
      "--get-url", "--format", "b[height<=720][protocol=https]/b[protocol=https]",
      player.address]
    stdout: StdioCollector { id: found; waitForEnd: true }
    onExited: code => {
      const source = found.text.trim()
      if (code === 127) { player.missing(); return }
      if (code !== 0 || !/^https:\/\/\S+$/.test(source)) { player.failed(); return }
      media.source = source
      media.play()
    }
  }

  MediaPlayer {
    id: media
    videoOutput: picture
    audioOutput: AudioOutput { id: sound }
    onErrorOccurred: player.failed()
  }
  VideoOutput { id: picture; anchors.fill: parent }
  // Without its codecs it says nothing at all.
  Timer { interval: 20000; running: !player.started; onTriggered: player.failed() }

  BugText {
    bug: player.bug
    anchors.centerIn: parent
    visible: !player.started
    text: player.bug.strings.t("panel.loading")
    size: 20
    color: "#9A9A9A"
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: if (player.playing) media.pause(); else media.play()
  }
  Rectangle {
    id: controls
    anchors.bottom: parent.bottom
    width: parent.width; height: player.bug.px(32)
    color: Qt.rgba(0, 0, 0, 0.6)
    visible: player.started && (mouse.containsMouse || seek.containsMouse || mute.containsMouse || !player.playing)

    BugText {
      id: time
      bug: player.bug
      x: player.bug.px(10); anchors.verticalCenter: parent.verticalCenter
      text: Format.clock((media.duration - media.position) / 1000)
      size: 18
      color: "#FFFFFF"
    }
    Rectangle {
      id: track
      anchors { left: time.right; right: speaker.left; margins: player.bug.px(12) }
      anchors.verticalCenter: parent.verticalCenter
      height: player.bug.px(4); radius: height / 2
      color: Qt.rgba(1, 1, 1, 0.3)
      Rectangle {
        width: parent.width * media.position / Math.max(1, media.duration); height: parent.height; radius: parent.radius
        color: player.bug.gold
      }
      MouseArea {
        id: seek
        anchors.fill: parent
        anchors.margins: -player.bug.px(10)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function go(x) {
          media.position = media.duration * Math.max(0, Math.min(1, (x + anchors.margins) / track.width))
        }
        onPressed: event => go(event.x)
        onPositionChanged: event => { if (pressed) go(event.x) }
      }
    }
    BugText {
      id: speaker
      bug: player.bug
      anchors { right: parent.right; rightMargin: player.bug.px(10); verticalCenter: parent.verticalCenter }
      text: sound.muted ? "\u{F075F}" : "\u{F057E}"
      size: 24
      color: "#FFFFFF"
      MouseArea {
        id: mute
        anchors.fill: parent
        anchors.margins: -player.bug.px(6)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: sound.muted = !sound.muted
      }
    }
  }
}
