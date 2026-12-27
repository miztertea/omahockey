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
  readonly property string link: on ? links[side] ?? "" : ""
  readonly property var reading: feed.readings[game] ?? null
  readonly property string trouble: failure || (on && !link && reading?.feed === "game" ? "none" : "")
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
    on = true
    learn()
  }
  function stop() { on = false; failure = "" }
  function fail(how) { failure = how; on = false }
  // Without ffmpeg, or by hand when it failed.
  function openInBrowser() {
    fail("elsewhere")
    Util.execArgv(["xdg-open", links[side]])
  }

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
