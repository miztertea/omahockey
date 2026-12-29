import QtQuick
import "../data/Game.js" as Game
import "../data/Schedule.js" as Schedule
import "../data/Teams.js" as Teams
import "../lib/Demo.js" as Demo
import "../lib/Settings.js" as Settings

// Decides what the scorebug shows and when: which game, popping up for
// favorites, and celebrations. It has no window of its own, so the tests can
// run it without a screen.
Item {
  id: root

  required property var feed
  readonly property var config: feed.config

  property var game: null             // on the scorebug: a reading from the feed
  property string mode: "game"        // or "next", for the next game's matchup
  property bool shown: false
  property bool trayOpen: false       // the panel about the game
  property bool pinned: false         // that stays when the scorebug goes
  onTrayOpenChanged: {
    if (trayOpen) {
      // It's about this one from here on, also once that begins.
      if (mode === "next" && nextGame) ahead = nextGame.id
      return
    }
    pinned = false
    if (!shown) afterHide.restart()
  }
  property bool listOpen: false       // the other games
  property bool listAlert: false      // somebody scored in one of those
  property bool goalFlash: false      // a followed team just did, for the bar
  property bool arranging: false      // up to be moved and resized

  readonly property alias clock: gameClock
  readonly property var board: demoing ? demoBoard
    : Schedule.board(feed.games, config, feed.readings, feed.now)
  // The next one, or another that was picked to look ahead to.
  property string ahead: ""
  readonly property var nextGame: {
    const picked = feed.find(ahead)
    return picked && Game.isAhead(picked.state) ? picked : feed.nextGames[0] ?? null
  }
  readonly property bool trayAvailable: mode === "next" ? !!nextGame : !!game
  // Under the scorebug, the list goes first.
  readonly property bool listInTheWay: listOpen && !config.panelAt
  readonly property bool panelShown: trayOpen && trayAvailable && !listInTheWay
  // What the scorebug and the panel are about, and that to look further into.
  readonly property var subject: mode === "next" ? nextGame : game
  readonly property string watching: !trayOpen || demoing ? "" : subject?.id ?? ""
  readonly property var details: demoing ? Demo.details() : feed.details
  readonly property var videos: demoing ? Demo.videos() : feed.videos
  // A demo's players and teams are real ones.
  readonly property var almanac: !demoing ? feed.almanac
    : Object.assign(Demo.almanac(), { player: feed.almanac.player, team: feed.almanac.team })
  readonly property string ourSide: {
    const team = side => ({ abbrev: mode === "next" ? nextGame?.[side] : game?.[side].abbrev })
    return demoing ? "home" : Teams.topSide({ away: team("away"), home: team("home") }, config.teams)
  }
  property string person: ""          // the player and the team that are open, to look up
  property string club: ""
  property string hinted: ""          // a player who may be next

  signal celebrateGoal(string side, bool big, bool both)
  signal celebrateWin(string side, string abbrev)
  signal celebrateMilestone(string side, var feat)
  // Something to send a notification about, and to whom: see listeners in
  // Settings.js. side: who scored or won.
  signal notice(string kind, var game, string side, var about, var to)

  GameClock {
    id: gameClock
    game: root.game; shown: root.shown || root.panelShown; listShown: root.shown && root.listOpen
  }

  function isFavorite(abbrev) { return demoing ? abbrev === game?.home.abbrev : config.favorites.includes(abbrev) }
  function isFollowed(abbrev) { return demoing ? isFavorite(abbrev) : config.teams.includes(abbrev) }
  // Whether a game may come up and be told about, and who we're for in it: a
  // favorite, or else a followed team, or both if it's followed for itself.
  function cares(g) {
    return demoing ? Schedule.teamsOf(g).some(isFavorite) : Schedule.hasBell(g, config)
  }
  function isForUs(g, side) {
    const known = [isFavorite, isFollowed].find(test => Schedule.teamsOf(g).some(test))
    return !known || known(g[side].abbrev)
  }

  // ---- Showing and hiding --------------------------------------------------

  // A game kept up in place of the feed's current one: it just ended, or a
  // favorite did something in it while the scorebug was away.
  property string held: ""
  property int finalHold: config.finalHold * 1000
  property bool poppedUp: false       // it came out by itself, for the held game
  property bool passing: false        // up for a set time
  property bool previewing: false     // up while its size is picked in the menu
  property var dismissed: ({})        // by game id: put away by hand
  property var dropped: ({})          // by game id: shown for its puck drop

  function show(what, ms = 0) {
    mode = what
    afterHide.stop()
    hideTimer.stop()
    shown = true
    passing = ms > 0
    if (ms) { hideTimer.interval = ms; hideTimer.restart() }
  }

  function hide() {
    hideTimer.stop()
    shown = false
    trayOpen = trayOpen && pinned && !demoing
    listOpen = listAlert = false
    passing = false
    arranging = false
    // The game under it changes only once it has faded.
    afterHide.restart()
  }

  Timer {
    id: afterHide
    interval: 250
    onTriggered: {
      if (root.demoing) root.game = null
      root.demoing = false
      // What's pinned stays on its game, and what's being fetched is still to come.
      if (root.trayOpen || root.awaited) return
      root.held = root.ahead = root.feed.guest = ""
      root.sync()
    }
  }

  Timer {
    id: hideTimer
    onTriggered: {
      // Not from under someone reading.
      const reading = root.trayOpen && !root.pinned
      if (reading || root.listOpen || root.arranging || root.previewing) { interval = 10000; restart(); return }
      // A finished game gives way to the next one on, if it was being
      // watched; a pop-up just goes.
      const next = root.feed.currentId
      if ((root.held || root.ahead) && next && next !== root.held && !root.poppedUp) {
        root.held = root.ahead = ""
        root.mode = "game"
        root.passing = false
        root.sync()
      } else {
        root.hide()
      }
    }
  }

  // For one of Settings.MOMENTS. One soon after another starts the time over.
  // The end of a game has a longer time of its own.
  function popUpFor(moment, g) {
    if (demoing || !config.moments.includes(moment) || !cares(g) || isReading(g)) return
    if (shown && Game.isFinal(g.state)) return
    if (!shown || (poppedUp && passing && held === g.id)) popUp(g.id, config.upFor * 1000)
  }

  // Somebody has the panel open on another game.
  function isReading({ id }) { return trayOpen && subject?.id !== id }

  function popUp(id, ms) {
    poppedUp = true
    held = id
    sync()
    show("game", ms)
  }

  // ---- What the user can do ------------------------------------------------

  // Each returns a word on what happened, for the command line.

  function toggle() {
    if (shown) {
      if (game && mode === "game" && !demoing) dismissed[game.id] = true
      hide()
      return "hidden"
    }
    endDemo()
    poppedUp = false
    held = ""
    sync()
    const latest = feed.finals.find(feed.isJustOver)
    if (game && feed.currentId === game.id) {
      delete dismissed[game.id]
      show("game")
    } else if (game && feed.isJustOver(game)) {
      show("game", 20000)
    } else if (latest) {
      lookBack(latest.id, false)
    } else if (nextGame) {
      show("next", 10000)
    } else {
      return "nothing to show"
    }
    return "shown"
  }

  function toggleTray() {
    if (!trayOpen && !shown && toggle() !== "shown") return "no game"
    if (awaited) showsAll = true       // it follows
    else if (trayOpen || trayAvailable) trayOpen = !trayOpen
    else return "no game"
    if (listInTheWay) listOpen = false
    return trayOpen ? "tray open" : "tray closed"
  }

  // Brings it out first if it has to.
  function togglePin() {
    if (!trayOpen && toggleTray() === "no game") return "no game"
    pinned = !pinned
    return pinned ? "pinned" : "unpinned"
  }

  function toggleList() {
    if (board.length < 2) return "only one game"
    if (!shown && toggle() !== "shown") return "nothing to show"
    listOpen = !listOpen
    listAlert = false
    if (listInTheWay && !pinned) trayOpen = false
    return listOpen ? "list open" : "list closed"
  }

  // Puts any of the games in the lists up on the scorebug. One that's over or
  // still to come is there for what's in the panel. all: open that for any.
  function select(id, all = false) {
    if (demoing) return false
    const found = feed.find(id)
    if (!found) return false
    const on = feed.select(id), later = !on && Game.isAhead(found.state)
    poppedUp = false
    held = awaited = ""
    ahead = later ? id : ""
    listOpen = false
    listAlert = false
    if (on && feed.readings[id]) {
      delete dismissed[id]
      sync()
      show("game")
      if (all) trayOpen = true
    } else if (later) {
      show("next", 10000)
      trayOpen = true
    } else {
      lookBack(id, all || !on)
    }
    return true
  }

  // The one that's up is no longer followed: it stays until it's put away.
  function holdOn(id) {
    if (demoing || subject?.id !== id || !(shown || trayOpen)) return
    if (mode === "next") ahead = id
    feed.guest = id
  }

  // A game that's over, or nobody was following, as soon as it's known what
  // happened in it.
  property string awaited: ""
  property bool showsAll: false       // with the panel
  function lookBack(id, all) {
    awaited = id
    showsAll = all
    // One of another year is nobody's but whoever looks at it.
    if (!feed.find(id)) feed.guest = id
    if (feed.readings[id]?.feed === "game") lookedBack()
    else feed.look(id)
  }
  function lookedBack() {
    if (!awaited || feed.readings[awaited]?.feed !== "game") return
    const on = awaited === feed.currentId
    held = on ? "" : awaited
    awaited = ""
    sync()
    show("game", on ? 0 : 20000)
    if (showsAll) trayOpen = true
  }

  // Out of reach, so everything is as it was.
  function lookFailed() {
    if (!awaited) return
    awaited = ""
    if (!shown && !trayOpen) feed.guest = ""
  }

  // From a notification: this game, on or just over. Never puts it away.
  function showGame(id) {
    if (demoing) { hide(); endDemo() }
    if (feed.readings[id] || Game.isAhead(feed.find(id)?.state)) {
      if (!select(id)) popUp(id, 20000)
      return "shown"
    }
    return shown ? "shown" : toggle()
  }

  function toggleArranging() {
    if (arranging) { arranging = false; return "done" }
    // Brings something out to arrange if it has to.
    if (!shown && toggle() !== "shown") { demo("live"); show("game", 10000) }
    if (!config.panelAt) trayOpen = false
    listOpen = false
    arranging = true
    arrangingTimer.restart()
    return "arranging"
  }

  // It ends by itself when left alone, but not in the middle of a drag.
  function dragging(on) { if (on) arrangingTimer.stop(); else arrangingTimer.restart() }
  Timer { id: arrangingTimer; interval: 15000; onTriggered: root.arranging = false }

  // Up for a look while its size is picked in the menu, and gone after.
  function preview(on) {
    if (on && !previewing && !shown) {
      previewing = true
      if (toggle() !== "shown") demo("live")
    } else if (!on && previewing) {
      previewing = false
      show(mode, 1500)
    }
  }

  // ---- Following the feed --------------------------------------------------

  Connections {
    target: root.feed
    function onUpdated() { root.lookedBack(); root.begin(); root.sync(); root.showPuckDrops() }
    function onLookFailed() { root.lookFailed() }
    // Later, so a game that just ended can be held first.
    function onCurrentIdChanged() { Qt.callLater(root.sync) }
    function onNowChanged() { root.noticeSoon() }
    function onStarted(game) {
      root.tell("start", game)
      root.popUpFor("upStart", game)
    }
    // Time can be put back on the clock after the horn, and then it all comes again.
    function onPeriod(game) {
      if (!root.isFirst("period" + game.period, game)) return
      root.tell("period", game)
      root.popUpFor("upPeriod", game)
    }
    function onPowerPlay(game, side) {
      const ours = root.isForUs(game, side)
      if (ours) root.tell("powerPlay", game, side)
      else root.tell("kill", game, side === "home" ? "away" : "home")
      if (ours) root.popUpFor("upPowerPlay", game)
    }
    function onMoment(game, kind, side, about) {
      // In and out again with every whistle, a goal under review, or a copy that
      // leaves out the penalties: once will do.
      const isOnce = ["break", "shootout", "pulled", "hatTrick", "fight"].includes(kind)
      // One that's over has started, also if that was before we were looking.
      if (kind === "break") root.isFirst("period" + about.period, game)
      if (!isOnce || root.isFirst(kind + side + (about.period ?? about), game)) root.tell(kind, game, side, about)
    }
    function onOvertime(game) {
      if (!root.isFirst("overtime", game)) return
      root.tell("overtime", game)
      root.popUpFor("upOvertime", game)
    }
    function onGoal(game, sides) { root.scored(game, sides) }
    function onMilestone(game, feat) { root.reached(game, feat) }
    function onFinished(game) { root.ended(game) }
  }

  function sync() {
    if (demoing) return
    const id = held || feed.currentId, latest = id ? feed.readings[id] : null
    if (latest) {
      if (latest !== game) game = latest
    } else if (game && !id && !awaited && !Game.isFinal(game.state)) {
      // Called off, or no longer a team of ours.
      game = null
      if (shown && mode === "game") hide()
    }
  }

  // The one that was looked ahead to is on: the panel stays with it.
  function begin() {
    if (mode !== "next") return
    if (ahead && Game.isLive(feed.readings[ahead]?.state)) {
      held = ahead === feed.currentId ? "" : ahead
      ahead = ""
      mode = "game"
    } else if (shown && !nextGame) {
      hide()
    }
  }

  // One that's on already doesn't come up just because it's followed now.
  function letBe(id) { if (Game.isLive(feed.find(id)?.state)) dropped[id] = true }

  function showPuckDrops() {
    if (demoing || config.show !== "game") return
    const top = feed.activeGames.find(({ id }) => id === feed.currentId)
    feed.activeGames.filter(cares).forEach(({ id, state }) => {
      if (!Game.isLive(state) || dropped[id] || !feed.readings[id]) return
      dropped[id] = true
      if (dismissed[id]) return
      if (id === feed.currentId && (!held || !shown)) {
        poppedUp = false
        held = ""
        sync()
        if (!shown || passing || mode === "next") show("game")
      } else if (shown) {
        listAlert = true
      } else if (!(top && cares(top)) && !isReading({ id })) {
        // The top team's has no bell.
        poppedUp = false
        held = id
        sync()
        show("game")
      }
    })
  }

  function scored(g, sides) {
    if (demoing) return
    sides.forEach(side => tell(isForUs(g, side) ? "goal" : "against", g, side))
    if (sides.some(side => isForUs(g, side))) popUpFor("upGoals", g)
    if (sides.some(side => !isForUs(g, side))) popUpFor("upAgainst", g)
    if (shown && mode === "game" && game && game.id === g.id) {
      celebrate(g, sides)
    } else if (Schedule.isFollowed(g, config)) {
      if (sides.some(side => isFollowed(g[side].abbrev))) flash()
      listAlert = listAlert || sides.some(side => isForUs(g, side))
    }
  }

  function celebrate(g, sides) {
    const ours = sides.filter(side => isFollowed(g[side].abbrev))
    const side = sides.find(s => isFavorite(g[s].abbrev)) || ours[0] || sides[0]
    if (ours.length) flash()
    goalSoon.play(side, ours.includes(side), sides.length > 1)
  }

  // A round number for one of ours: see Milestones.js.
  function reached(g, feat) {
    if (demoing || !isFollowed(feat.team)) return
    tell("milestone", g, sideOf(g, feat.team), feat)
    if (isFavorite(feat.team)) popUpFor("upMilestone", g)
    if (shown && mode === "game" && game?.id === g.id) featSoon.add(sideOf(g, feat.team), feat)
  }
  function sideOf(g, team) { return g.home.abbrev === team ? "home" : "away" }

  // The final horn. The game stays a little longer, and comes out for it even if
  // the scorebug was put away.
  function ended(g) {
    if (demoing) return
    const side = g.home.score > g.away.score ? "home" : "away", winner = g[side].abbrev
    tell("final", g, side)

    const watching = shown && mode === "game" && !!game && game.id === g.id
    const moment = isForUs(g, side) ? "upWin" : "upLoss"
    const comesOut = !shown && !isReading(g) && cares(g) && config.moments.includes(moment)
    if (watching) {
      held = g.id
      sync()
      show("game", finalHold)
    } else if (comesOut) {
      popUp(g.id, finalHold)
    }

    if (!isFollowed(winner)) return
    flash()
    if (!watching && !comesOut) listAlert = listAlert || shown
    else winSoon.play(side, winner)
  }

  function flash() { goalFlash = true; flashTimer.restart() }
  Timer { id: flashTimer; interval: 8000; onTriggered: root.goalFlash = false }

  // A moment for the new score to land first. The win waits its turn behind an
  // overtime goal.
  Cue { id: goalSoon; interval: 250; onTriggered: root.celebrateGoal(...what) }
  Cue { id: winSoon; interval: 350; onTriggered: root.celebrateWin(...what) }
  // Two at once take turns, after the goal.
  Timer {
    id: featSoon
    property var feats: []
    function add(...feat) { feats = feats.concat([feat]); restart() }
    interval: 350
    onTriggered: {
      feats.forEach(feat => root.celebrateMilestone(...feat))
      feats = []
    }
  }
  component Cue: Timer {
    property var what: []
    function play(...args) { what = args; restart() }
  }

  // ---- Notifications -------------------------------------------------------

  property var told: ({})             // what's only said once a game

  function isFirst(what, { id }) {
    const key = id + what, first = !told[key]
    told[key] = true
    return first
  }
  function tell(kind, g, side = "", about = "") {
    if (demoing || !cares(g)) return
    const to = Settings.listeners(config).filter(listener => Settings.wants(listener, kind, Game.isFinal(g.state)))
    if (to.length) notice(kind, g, side, about, to)
  }

  // Each as long before as they want.
  function noticeSoon() {
    if (demoing) return
    const listeners = Settings.listeners(config)
    new Set(listeners.map(({ notifySoon }) => notifySoon).filter(Boolean)).forEach(minutes => {
      Schedule.startingSoon(feed.games, config, feed.now, minutes).filter(cares).forEach(g => {
        const to = listeners.filter(({ id = "", notifySoon }) => notifySoon === minutes && isFirst("soon" + id, g))
        if (to.length) notice("soon", g, "", "", to)
      })
    })
  }

  // ---- Demo ----------------------------------------------------------------

  property bool demoing: false
  property var demoBoard: []
  property var demoSteps: []
  property int demos: 0

  function demo(name) {
    demoTimer.stop()
    if (name === "off") {
      if (demoing) game = null
      hide()
      return "ok"
    }
    if (name === "next") {
      endDemo()
      show("next", 10000)
      return nextGame ? "ok" : "no next game"
    }
    const steps = Demo.story(name, config.teams)
    if (!steps) return "one of: " + Demo.NAMES.join(" ")

    demoing = true
    held = ""
    trayOpen = false
    listOpen = name === "list"
    listAlert = name === "alert"
    // Each with an id of its own, so nothing carries over from the last one.
    demos = demos % 900 + 1
    steps.forEach(step => { step.game.id = String(2099020000 + demos) })
    demoSteps = steps
    playDemo()
    // For a minute, or as long as somebody's reading.
    if (name === "panel") { trayOpen = true; show("game", 60000) }
    return "ok"
  }

  function endDemo() {
    if (demoing) game = null
    demoing = false
  }

  function playDemo() {
    if (!demoing) return
    const { game: next, feat } = demoSteps.shift(), sides = Game.goalsBetween(game, next)
    const wasOn = !!game && game.id === next.id && Game.isLive(game.state)
    next.taken = Date.now()
    demoBoard = Demo.board(next, Date.now())
    game = next
    show("game", wasOn && Game.isFinal(next.state) ? finalHold : 0)
    if (sides.length) celebrate(next, sides)
    if (feat) featSoon.add(sideOf(next, feat.team), feat)
    // A win is for the horn, not for a game that was over already.
    if (wasOn && Game.isFinal(next.state)) {
      flash()
      winSoon.play("home", next.home.abbrev)
    }
    if (!demoSteps.length) return
    if (demoSteps[0].after) { demoTimer.interval = demoSteps[0].after; demoTimer.restart() }
    else playDemo()
  }

  Timer { id: demoTimer; onTriggered: root.playDemo() }
}
