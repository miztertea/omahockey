import QtQuick
import "../data/Game.js" as Game

// The scorebug's clock, ticking between two readings.
Item {
  id: clock

  // Ticks on screen only when somebody's looking.
  property bool shown: false
  // Keeps now going, for the clocks in the list of games.
  property bool listShown: false

  property var game: null
  property real now: Date.now()
  readonly property real seconds: game ? Game.secondsLeft(game, now) : 0
  readonly property real penaltySeconds: game ? Game.penaltyLeft(game, now) : -1

  function set(next) {
    now = Date.now()
    game = next
  }

  Timer {
    interval: 200
    repeat: true
    triggeredOnStart: true
    running: clock.listShown || (clock.shown && !!clock.game && Game.counts(clock.game))
    onTriggered: clock.now = Date.now()
  }
}
