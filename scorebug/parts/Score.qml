import QtQuick
import qs.Commons
import "../../data/Teams.js" as Teams
import "../../lib"

// A team's score: rolls over to a new number, flashes for a goal, then keeps
// a slow gold glow for a while.
Rectangle {
  id: box

  required property var bug
  required property var team
  property real size: 50
  // The box and the number on it, when nothing's going on.
  property color fill: bug.paper
  property color textColor: bug.ink

  readonly property bool flashed: team.scoring && flashTimer.on
  readonly property color lettering: flashed ? Teams.textOn(team.accent) : glow > 0.45 ? bug.ink : textColor
  function mix(from, to) { return from + (to - from) * glow }

  visible: !bug.nextMode
  clip: true
  color: flashed ? team.accent
    : Qt.rgba(mix(fill.r, bug.gold.r), mix(fill.g, bug.gold.g), mix(fill.b, bug.gold.b), 1)

  Timer {
    id: flashTimer
    property bool on: false
    interval: 260
    repeat: true
    running: box.team.scoring
    onRunningChanged: on = running
    onTriggered: on = !on
  }

  // ---- Glow ----------------------------------------------------------------

  property real glow: 0                 // 0 for its own color, 1 for gold

  function startGlow(ms = 30000) {
    glowFade.stop()
    glowEnd.interval = ms
    glowEnd.restart()
    glowPulse.restart()
  }
  function fadeGlow() {
    glowEnd.stop()
    if (!glowPulse.running && glow === 0) return
    glowPulse.stop()
    glowFade.start()
  }
  function stopGlow() {
    glowEnd.stop()
    glowPulse.stop()
    glowFade.stop()
    glow = 0
  }

  Timer { id: glowEnd; onTriggered: box.fadeGlow() }
  SequentialAnimation {
    id: glowPulse
    loops: Animation.Infinite
    Pulse { to: 1 }
    Pulse { to: 0.2 }
  }
  component Pulse: NumberAnimation {
    target: box; property: "glow"
    duration: Style.duration(1200); easing.type: Easing.InOutSine
  }
  NumberAnimation {
    id: glowFade
    target: box; property: "glow"; to: 0
    duration: Style.duration(900); easing.type: Easing.OutCubic
  }

  // ---- The number ----------------------------------------------------------

  readonly property string gameId: bug.game ? bug.game.id : ""
  readonly property int score: team.score
  property string shownId: ""
  property int shown: 0
  property int previous: 0
  property real roll: 1                 // from 0, previous, to 1, shown

  onGameIdChanged: update()
  onScoreChanged: update()
  Component.onCompleted: update()

  // Either may change first when another game goes up, so this goes by the game
  // itself: a different one's score isn't a goal.
  function update() {
    if (!bug.game) return
    const score = bug.game[team.side].score
    if (bug.game.id !== shownId) {
      shownId = bug.game.id
      stopGlow()
      rolling.stop()
      roll = 1
    } else if (score !== shown) {
      previous = shown
      rolling.restart()
      // Taken back on review.
      if (score < shown) fadeGlow()
    }
    shown = score
  }

  EaseOut { id: rolling; target: box; property: "roll"; from: 0; to: 1; ms: 260 }

  Digits { visible: box.roll < 1; text: String(box.previous); offset: -box.roll }
  Digits { text: String(box.shown); offset: 1 - box.roll }

  component Digits: BugText {
    property real offset: 0             // in heights of the box
    bug: box.bug
    anchors.horizontalCenter: parent.horizontalCenter
    y: (box.height - height) / 2 + offset * box.height
    color: box.lettering
    size: box.size
  }
}
