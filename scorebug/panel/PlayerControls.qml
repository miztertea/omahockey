import QtQuick
import qs.Commons
import "../../lib/Format.js" as Format
import "../parts"

// What's over a video: play and pause, how far it is, the sound, and fullscreen.
// They're there at the start, while it's paused, and when the mouse moves.
Item {
  id: controls

  required property var bug
  required property var deck            // see Player.qml
  readonly property bool full: deck.full
  readonly property real unit: full ? 1.6 : 1.2
  readonly property bool busy: play.hovered || sound.hovered || size.hovered || seek.hovered || volume.hovered
  readonly property bool shown: !deck.playing || busy || lingering.running

  function px(n) { return bug.px(n * unit) }
  function wake() { lingering.restart() }

  Component.onCompleted: wake()
  Timer { id: lingering; interval: 2500 }

  // The picture itself: a click plays or pauses, and two make it big or small.
  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: controls.shown ? Qt.PointingHandCursor : Qt.BlankCursor
    onPositionChanged: controls.wake()
    onExited: lingering.stop()
    onClicked: { controls.wake(); controls.deck.toggle() }
    onDoubleClicked: controls.deck.full = !controls.full
  }

  Rectangle {
    anchors.centerIn: parent
    visible: !controls.deck.playing
    width: controls.px(72); height: width; radius: width / 2
    color: Qt.rgba(0, 0, 0, 0.6)
    border { width: controls.px(2); color: "#FFFFFF" }
    BugText {
      bug: controls.bug
      anchors.centerIn: parent
      text: play.icon
      size: 48 * controls.unit
      color: "#FFFFFF"
    }
  }

  Rectangle {
    anchors.bottom: parent.bottom
    width: parent.width; height: controls.px(72)
    opacity: controls.shown ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(150) } }
    gradient: Gradient {
      GradientStop { position: 0; color: "transparent" }
      GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.85) }
    }

    Slide {
      id: seek
      bug: controls.bug; unit: controls.unit
      x: controls.px(16); y: controls.px(14)
      width: parent.width - 2 * x
      value: controls.deck.position / Math.max(1, controls.deck.duration)
      onPicked: part => controls.deck.seek(part * controls.deck.duration)
    }
    Row {
      x: controls.px(10)
      anchors { bottom: parent.bottom; bottomMargin: controls.px(6) }
      spacing: controls.px(6)
      Button {
        id: play
        readonly property bool over: controls.deck.over
        icon: over ? "\u{F0459}" : controls.deck.playing ? "\u{F03E4}" : "\u{F040A}"
        name: over ? "replay" : controls.deck.playing ? "pause" : "play"
        onClicked: controls.deck.toggle()
      }
      Button {
        id: sound
        icon: controls.bug.muted ? "\u{F075F}" : "\u{F057E}"
        name: controls.bug.muted ? "unmute" : "mute"
        onClicked: controls.bug.muted = !controls.bug.muted
      }
      Slide {
        id: volume
        bug: controls.bug; unit: controls.unit
        width: controls.px(80)
        value: controls.bug.muted ? 0 : controls.bug.volume
        onPicked: value => { controls.bug.volume = value; controls.bug.muted = value === 0 }
      }
      BugText {
        bug: controls.bug
        height: controls.px(28); leftPadding: controls.px(10)
        verticalAlignment: Text.AlignVCenter
        text: Format.clock(Math.floor(controls.deck.position / 1000)) + " / "
          + Format.clock(Math.floor(controls.deck.duration / 1000))
        size: 18 * controls.unit
        color: "#FFFFFF"
      }
    }
    Button {
      id: size
      anchors { right: parent.right; rightMargin: controls.px(10); bottom: parent.bottom; bottomMargin: controls.px(6) }
      icon: controls.full ? "\u{F0294}" : "\u{F0293}"
      name: controls.full ? "exitFullscreen" : "fullscreen"
      onClicked: controls.deck.full = !controls.full
    }
  }

  component Button: IconButton {
    bug: controls.bug; unit: controls.unit
    above: true
    color: "#FFFFFF"
  }
}
