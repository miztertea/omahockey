import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/Skins.js" as Skins

// A spring game by game: play it, or drag along to any night. Each game is a
// mark in the winner's color, taller for each overtime.
Item {
  id: replay

  required property real unit
  required property var strings
  required property var spring          // see Springs.js
  required property var games           // see Bracket.inOrder
  required property int count           // how many have been played
  property color accent: Commons.Color.accent
  property string caption: ""
  signal picked(int count)

  function px(n) { return Math.round(n * unit) }
  readonly property color ink: Commons.Color.popups.text
  property alias playing: clock.running
  function toggle() {
    if (!playing && count >= games.length) picked(0)
    clock.running = !clock.running
  }
  readonly property int year: spring?.year ?? 0
  onYearChanged: clock.stop()

  // The whole of it in half a minute or so.
  Timer {
    id: clock
    interval: Util.clamp(30000 / Math.max(1, replay.games.length), 260, 1200)
    repeat: true
    onTriggered: {
      if (replay.count < replay.games.length) replay.picked(replay.count + 1)
      if (replay.count >= replay.games.length) stop()
    }
  }

  component Knob: Rectangle {
    id: knob
    property alias icon: glyph.text
    signal clicked()
    width: replay.px(34); height: width; radius: width / 2
    color: Util.alpha(replay.ink, press.containsMouse ? 0.24 : 0.12)
    opacity: enabled ? 1 : 0.4
    Lettering { id: glyph; unit: replay.unit; anchors.centerIn: parent; size: 17 }
    ClickArea { id: press; onClicked: knob.clicked() }
  }
  Row {
    id: knobs
    anchors.verticalCenter: parent.verticalCenter
    spacing: replay.px(6)
    Knob { icon: "\u{F04AE}"; enabled: replay.count > 0; onClicked: { clock.stop(); replay.picked(replay.count - 1) } }
    Knob { icon: replay.playing ? "\u{F03E4}" : "\u{F040A}"; onClicked: replay.toggle() }
    Knob {
      icon: "\u{F04AD}"
      enabled: replay.count < replay.games.length
      onClicked: { clock.stop(); replay.picked(replay.count + 1) }
    }
  }

  Item {
    id: track
    x: knobs.width + replay.px(18)
    width: parent.width - x; height: parent.height
    readonly property real step: width / Math.max(1, replay.games.length)

    Lettering {
      id: words
      unit: replay.unit
      width: parent.width
      elide: Text.ElideRight
      text: replay.caption
      size: 13
      font.bold: true
    }
    Repeater {
      model: replay.games
      delegate: Rectangle {
        required property int index
        required property var modelData
        readonly property bool seen: index < replay.count
        readonly property var game: modelData.game
        readonly property var sides: replay.spring?.series.find(one => one.letter === modelData.letter)?.sides ?? []
        readonly property int winner: game.score[0] > game.score[1] ? 0 : game.score[0] < game.score[1] ? 1 : -1
        x: index * track.step; width: Math.max(1, track.step - Math.max(1, replay.px(track.step > 9 ? 2 : 1)))
        height: replay.px(13 + 4 * Math.min(3, game.overtimes))
        y: rail.y - height - replay.px(2)
        color: seen && sides[winner] ? Qt.lighter(sides[winner].team.primary, 1.25) : replay.ink
        opacity: seen ? 1 : 0.2
        border { width: seen ? 1 : 0; color: Util.alpha(replay.ink, 0.35) }
      }
    }
    // The rounds, under their games.
    Rectangle {
      id: rail
      anchors { bottom: parent.bottom; bottomMargin: replay.px(15) }
      width: parent.width; height: Math.max(2, replay.px(3))
      color: Util.alpha(replay.ink, 0.18)
      Rectangle { width: replay.count * track.step; height: parent.height; color: replay.accent }
    }
    Repeater {
      model: replay.spring?.rounds ?? []
      delegate: Lettering {
        required property int index
        required property string modelData
        readonly property int from: replay.games.findIndex(({ round }) => round === index)
        readonly property int next: replay.games.findIndex(({ round }) => round > index)
        unit: replay.unit
        visible: from >= 0
        x: from * track.step
        anchors.bottom: parent.bottom
        width: ((next < 0 ? replay.games.length : next) - from) * track.step - replay.px(4)
        elide: Text.ElideRight
        text: modelData
        size: 10
        muted: true
      }
    }
    Rectangle {
      x: replay.count * track.step - width / 2
      anchors.verticalCenter: rail.verticalCenter
      width: replay.px(13); height: width; radius: width / 2
      color: "#FFFFFF"
      border { width: Math.max(1, replay.px(2)); color: Skins.GOLD }
    }
    MouseArea {
      anchors { fill: parent; topMargin: words.height }
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      preventStealing: true
      function go(x) {
        clock.stop()
        replay.picked(Util.clamp(Math.ceil(x / track.step), 0, replay.games.length))
      }
      onPressed: mouse => go(mouse.x)
      onPositionChanged: mouse => { if (pressed) go(mouse.x) }
    }
  }
}
