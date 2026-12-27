import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Io

// Plays one of the league's clips. yt-dlp, which comes with Omarchy, finds the
// address of the video.
Item {
  id: player

  required property var bug
  required property string address       // of the page it's on
  signal missing()                      // yt-dlp isn't installed
  signal failed()
  readonly property bool playing: media.playbackState === MediaPlayer.PlayingState
  readonly property bool over: media.mediaStatus === MediaPlayer.EndOfMedia
  readonly property real position: media.position
  readonly property real duration: media.duration
  property bool started: false
  onPositionChanged: if (position > 0) started = true
  property bool full: false             // over the whole screen
  property var cinema: null             // in a window of its own, only then
  onFullChanged: {
    const old = cinema
    cinema = !full ? null
      : Qt.createComponent("Cinema.qml").createObject(player, { deck: player, screen: QsWindow.window.screen })
    old?.destroy()
  }

  function toggle() { if (playing) media.pause(); else media.play() }
  function seek(ms) { media.position = Math.max(0, Math.min(duration, ms)) }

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
    audioOutput: AudioOutput { volume: player.bug.volume; muted: player.bug.muted }
    onErrorOccurred: player.failed()
  }
  // Without its codecs it says nothing at all.
  Timer { interval: 20000; running: !player.started; onTriggered: player.failed() }

  // Moves to the big window and back, without missing a beat.
  Item {
    id: stage
    parent: cinema?.contentItem ?? player
    anchors.fill: parent
    VideoOutput { id: picture; anchors.fill: parent }
    Notice { bug: player.bug; anchors.centerIn: parent; visible: !player.started }
    Loader {
      anchors.fill: parent
      active: player.started
      sourceComponent: PlayerControls { bug: player.bug; deck: player }
    }
  }
}
