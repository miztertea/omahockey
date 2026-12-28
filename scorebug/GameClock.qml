import QtQuick
import Quickshell
import "../data/Game.js" as Game

// The scorebug's clock, ticking between two readings. On the second, like every
// other clock on the screen.
Item {
  id: clock

  // Ticks on screen only when somebody's looking.
  property bool shown: false
  // Keeps now going, for the clocks in the list of games.
  property bool listShown: false

  property var game: null
  readonly property real now: ticks.date.getTime()
  readonly property real seconds: game ? Game.secondsLeft(game, now) : 0
  readonly property bool old: !!game && Game.isOld(game, now)
  readonly property real penaltySeconds: game ? Game.penaltyLeft(game, now) : -1

  SystemClock {
    id: ticks
    enabled: clock.listShown || (clock.shown && !!clock.game && Game.isLive(clock.game.state))
  }
}
