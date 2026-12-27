import QtQuick
import qs.Commons
import "data/Game.js" as Game
import "data/Schedule.js" as Schedule
import "data/Teams.js" as Teams

// Whose broadcast is on: a game's, from either team's own booth. It goes on
// whatever the scorebug shows. Radio.qml is what plays it.
Item {
  id: tuner

  required property var feed

  property string game: ""              // stays when it's off, for the next time
  property string side: ""              // "away" or "home"
  property bool on: false
  property string failure: ""           // "failed", or "elsewhere" for in the browser
  // The league takes these away at the final, with the postgame still to come.
  property var links: ({})
  readonly property string link: on && !waiting ? links[side] ?? "" : ""
  readonly property var reading: feed.readings[game] ?? null
  readonly property string trouble: failure || (waiting ? "again"
    : on && !link && reading?.feed === "game" ? "none" : "")
  readonly property bool busy: on || failure !== ""
  readonly property string team: busy ? feed.find(game)?.[side] ?? "" : ""

  // side: "" for our own team's.
  function tune(id, which) {
    const found = feed.find(id)
    if (!found) return
    if (id !== game) links = {}
    game = id
    side = which || Teams.topSide({ away: { abbrev: found.away }, home: { abbrev: found.home } }, feed.config.teams)
    failure = ""
    waiting = false
    drops = 0
    on = true
    learn()
  }
  function stop() { on = waiting = false; failure = "" }
  function fail(how) { failure = how; on = waiting = false }
  // Without ffmpeg, or by hand when it failed.
  function openInBrowser() {
    fail("elsewhere")
    Util.execArgv(["xdg-open", links[side]])
  }

  // ---- A lost signal -------------------------------------------------------

  // It's tried again, 2 seconds later at first and then less and less often, for
  // a few minutes: time to wake up and find the network. After the final it's
  // rather that they've gone home.
  property int second: 1000
  property int drops: 0
  property bool waiting: false
  function drop() {
    if (drops < 8) waiting = true
    else if (Game.isFinal(reading?.state)) stop()
    else fail("failed")
  }
  Timer {
    interval: Math.min(30, 2 ** (tuner.drops + 1)) * tuner.second
    running: tuner.waiting
    onTriggered: { tuner.drops++; tuner.waiting = false }
  }
  // Fine for a minute, the next one is a new one.
  Timer { interval: 60 * tuner.second; running: tuner.link !== ""; onTriggered: tuner.drops = 0 }

  // ---- Where it is ---------------------------------------------------------

  onReadingChanged: learn()
  function learn() {
    const { away, home } = reading?.radio ?? {}
    if (!on || !away && !home) return
    if (!reading.radio[side]) side = away ? "away" : "home"
    links = { away, home }
  }

  // Not all night, if it's forgotten.
  Timer {
    interval: 30 * 60000
    running: tuner.on && Game.isFinal(tuner.reading?.state)
    onTriggered: tuner.stop()
  }

  // The last one again while it's on the air, or your top team's. "" for neither.
  function likely() {
    const last = feed.find(game)
    return last && Schedule.isOnAir(last, Date.now()) ? game : feed.activeGames[0]?.id ?? ""
  }
}
