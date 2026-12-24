import QtQuick
import qs.Commons
import "../Model.js" as Model

// A side's score: rolls over to a new number, flashes for a goal, then keeps
// a slow gold pulse for a while.
Rectangle {
  id: box
  required property var bug
  property string side: "away"
  property real size: 50
  // The box and the number on it, when nothing's going on.
  property color fill: bug.paper
  property color ink: bug.ink
  readonly property int value: bug.game ? bug.game[side].score : 0
  readonly property string gameId: bug.game ? bug.game.id : ""
  readonly property color accent: side === "home" ? bug.homeColors.a : bug.awayColors.a
  readonly property bool flashing: bug.goalOn && bug.goalSide === side
  property int shown: 0
  property int previous: 0
  property real roll: 1
  visible: !bug.nextMode
  clip: true
  // 0 = its own color, 1 = gold.
  property real glow: 0
  color: flashing && flashTick.on ? accent
    : Qt.rgba(fill.r + (bug.gold.r - fill.r) * glow,
              fill.g + (bug.gold.g - fill.g) * glow,
              fill.b + (bug.gold.b - fill.b) * glow, 1)
  readonly property color lettering: flashing && flashTick.on ? Model.textOn(String(accent))
    : glow > 0.45 ? bug.ink : ink

  function startGlow(ms) {
    glowFade.stop()
    glowEnd.interval = ms || 30000
    glowPulse.restart()
    glowEnd.restart()
  }
  function fadeGlow() {
    if (!glowPulse.running && glow === 0) return
    glowPulse.stop(); glowEnd.stop()
    glowFade.start()
  }
  function stopGlow() {
    glowPulse.stop(); glowEnd.stop(); glowFade.stop()
    glow = 0
  }
  SequentialAnimation {
    id: glowPulse
    loops: Animation.Infinite
    NumberAnimation { target: box; property: "glow"; to: 1; duration: Style.duration(1200); easing.type: Easing.InOutSine }
    NumberAnimation { target: box; property: "glow"; to: 0.2; duration: Style.duration(1200); easing.type: Easing.InOutSine }
  }
  Timer {
    id: glowEnd
    interval: 30000
    onTriggered: { glowPulse.stop(); glowFade.start() }
  }
  NumberAnimation { id: glowFade; target: box; property: "glow"; to: 0; duration: Style.duration(900); easing.type: Easing.OutCubic }

  // Another game on the strip isn't a goal. Which of gameId and value
  // updates first isn't fixed, so go by the game itself.
  property string lastGame: ""
  function settle() {
    if (!bug.game || bug.game.id === lastGame) return false
    lastGame = bug.game.id
    stopGlow()
    rollAnim.stop()
    shown = bug.game[side].score
    roll = 1
    return true
  }
  onGameIdChanged: settle()
  onValueChanged: {
    if (settle()) return
    // A goal taken back on review: drop its glow.
    if (value < shown) fadeGlow()
    if (value === shown) return
    previous = shown
    shown = value
    rollAnim.restart()
  }
  Component.onCompleted: settle()

  Timer {
    id: flashTick
    property bool on: false
    interval: 260; repeat: true
    running: box.flashing
    onRunningChanged: on = running
    onTriggered: on = !on
  }

  BugText {
    bug: box.bug
    anchors.horizontalCenter: parent.horizontalCenter
    y: (box.height - height) / 2 - box.roll * box.height
    visible: box.roll < 1
    text: String(box.previous); color: box.lettering; size: box.size
  }
  BugText {
    bug: box.bug
    anchors.horizontalCenter: parent.horizontalCenter
    y: (box.height - height) / 2 + (1 - box.roll) * box.height
    text: String(box.shown)
    color: box.lettering; size: box.size
  }
  NumberAnimation {
    id: rollAnim
    target: box; property: "roll"; from: 0; to: 1
    duration: Style.duration(260); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut
  }
}
