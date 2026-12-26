import QtQuick
import "../data/Game.js" as Game

// The clock between two readings: counts on by itself, and takes on a new
// reading without a jump unless it's really somewhere else.
Item {
  id: clock

  // Ticks on screen only when somebody's looking.
  property bool shown: false
  // Keeps now going, for the clocks in the list of games.
  property bool listShown: false

  property real seconds: 0
  property real penaltySeconds: -1    // left in a power play, or -1
  property real now: Date.now()

  property var game: null
  property real base: 0               // seconds and penaltySeconds, at stamp
  property real penaltyBase: -1
  property real stamp: 0
  // Seconds an intermission's clock is behind the league's; run fast to absorb.
  property real behind: 0

  // The league says running: false in an intermission, but the break counts.
  function counting(g) { return !!g && Game.isLive(g.state) && (g.running || g.intermission) }

  function tick() {
    now = Date.now()
    const elapsed = counting(game) ? (now - stamp) / 1000 : 0
    // At half again the speed until it has caught up.
    const extra = Math.min(behind, elapsed * 0.5)
    seconds = Math.max(0, base - elapsed - extra)
    penaltySeconds = penaltyBase >= 0 ? Math.max(0, penaltyBase - elapsed) : -1
  }

  function set(next) {
    tick()
    // The same stretch of play or intermission: go on smoothly from here.
    const same = counting(game) && counting(next) && game.id === next.id
      && game.period === next.period && game.intermission === next.intermission
    // A reading has run on since it was taken.
    const age = counting(next) ? Math.max(0, Math.min(60, (Date.now() - next.taken) / 1000)) : 0
    const league = Math.max(0, next.seconds - age)
    const left = next.situation ? next.situation.seconds : -1
    const leaguePenalty = left >= 0 ? Math.max(0, left - age) : -1
    const near = (a, b) => same && a >= 0 && b >= 0 && Math.abs(a - b) < 2

    behind = 0
    if (same && next.intermission) {
      // This one only runs down, so a reading above ours is just an old copy,
      // unless it's far off and the break was extended. Below, we're behind.
      base = league - seconds > 60 ? league : seconds
      behind = Math.max(0, seconds - league)
    } else {
      base = near(seconds, league) ? seconds : league
    }
    penaltyBase = near(penaltySeconds, leaguePenalty) ? penaltySeconds : leaguePenalty
    game = next
    stamp = Date.now()
    tick()
  }

  Timer {
    interval: 200
    repeat: true
    running: clock.listShown || (clock.shown && clock.counting(clock.game))
    onTriggered: clock.tick()
  }
}
