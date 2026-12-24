import QtQuick
import "Model.js" as Model
import "League.js" as League
import "Demo.js" as Demo

// Decides what the scorebug shows and when: which game, popping up for
// favorites, celebrations, and the clock between polls. No window of its own,
// so the tests can run it without a screen.
Item {
  id: root

  required property var feed
  readonly property var config: feed.config

  // The game on the scorebug: a reading from the feed.
  property var live: null
  property bool bugShown: false
  property string bugMode: "game"
  property bool trayOpen: false
  property bool listOpen: false
  property bool listAlert: false
  property bool goalFlash: false
  // A game kept up in place of the current one: it just ended, or a favorite
  // did something in it while the scorebug was away.
  property string hold: ""
  property int finalHold: 90000
  property bool peeking: false
  // Up to be resized: handles showing, and it doesn't go away meanwhile.
  property bool sizing: false

  property var dismissed: ({})
  property var autoShown: ({})

  signal celebrate(string side, bool big, bool both)
  signal celebrateWin(string side, string abbrev)
  // Something to send a notification about. game: a reading, or for "soon"
  // the game from the schedule. side: who scored or won.
  signal notice(string kind, var game, string side)

  property bool demoActive: false
  property var demoBoard: []
  readonly property var board: demoActive ? demoBoard
    : League.board(feed.games, config.teams, feed.readings, feed.now)
  readonly property var nextGame: feed.nextGames.length ? feed.nextGames[0] : null

  readonly property bool trayAvailable: !!live && bugMode === "game"

  function isFavorite(abbrev) { return demoActive ? abbrev === "CAR" : config.favorites.indexOf(abbrev) >= 0 }
  function isTracked(abbrev) { return demoActive ? abbrev === "CAR" : config.teams.indexOf(abbrev) >= 0 }

  // ---- Showing and hiding ------------------------------------------------

  function showBug(mode, ms) {
    bugMode = mode
    afterHide.stop()
    hideTimer.stop()
    bugShown = true
    peeking = !!ms
    if (ms) { hideTimer.interval = ms; hideTimer.restart() }
  }

  function hideBug() {
    hideTimer.stop()
    bugShown = false
    trayOpen = false
    listOpen = false
    peeking = false
    sizing = false
    // The game under it changes only once it has faded.
    afterHide.restart()
  }

  Timer {
    id: afterHide
    interval: 250
    onTriggered: {
      root.demoActive = false
      root.hold = ""
      root.sync()
    }
  }

  Timer {
    id: hideTimer
    onTriggered: {
      // Not from under someone reading.
      if (root.trayOpen || root.listOpen || root.sizing || root.previewing) { interval = 10000; restart(); return }
      // A finished game gives way to the next one on, if it was being
      // watched; a pop-up just goes.
      if (root.hold && root.feed.currentId && root.feed.currentId !== root.hold && !root.popped) {
        root.hold = ""
        root.peeking = false
        root.sync()
        return
      }
      root.hideBug()
    }
  }
  // Whether the bug came out by itself for the game on hold.
  property bool popped: false

  function popUp(id, ms) {
    popped = true
    hold = id
    sync()
    showBug("game", ms)
  }

  function toggle() {
    if (bugShown) {
      if (live && !demoActive) dismissed[live.id] = true
      hideBug()
      return "hidden"
    }
    if (demoActive) demoActive = false
    popped = false
    hold = ""
    sync()
    if (live && (feed.currentId === live.id)) {
      delete dismissed[live.id]
      showBug("game")
    } else if (live && Model.isFinal(live.state) && Date.now() - live.start < 8 * 3600000) {
      showBug("game", 20000)
    } else if (nextGame) {
      showBug("next", 10000)
    } else {
      return "nothing to show"
    }
    return "shown"
  }

  // Resize mode. Brings something out to resize if it has to.
  function offerSizing() {
    if (!bugShown && toggle() !== "shown") { demo("live"); showBug("game", 10000) }
    trayOpen = false
    listOpen = false
    sizing = true
    sizingTimer.restart()
  }

  function toggleSizing() {
    if (sizing) sizing = false
    else offerSizing()
    return sizing ? "resizing" : "done"
  }

  // It ends by itself when left alone; not in the middle of a drag.
  function sizingBusy(busy) { if (busy) sizingTimer.stop(); else sizingTimer.restart() }
  Timer { id: sizingTimer; interval: 15000; onTriggered: root.sizing = false }

  // Up for a look while its size is picked in the settings, and gone after.
  property bool previewing: false
  function preview(on) {
    if (on && !previewing && !bugShown) {
      previewing = true
      if (toggle() !== "shown") demo("live")
    } else if (!on && previewing) {
      previewing = false
      showBug(bugMode, 1500)
    }
  }

  // From a notification: this game, on or just over. Never puts it away.
  function show(id) {
    if (demoActive) { hideBug(); demoActive = false }
    if (feed.readings[id] && select(id)) return "shown"
    if (feed.readings[id]) { popUp(id, 20000); return "shown" }
    return bugShown ? "shown" : toggle()
  }

  function toggleTray() {
    if (!live) return "no game"
    if (!bugShown) { if (toggle() !== "shown" || bugMode !== "game") return "no game"; trayOpen = true }
    else trayOpen = !trayOpen && trayAvailable
    if (trayOpen) listOpen = false
    return trayOpen ? "tray open" : "tray closed"
  }

  function toggleList() {
    if (board.length < 2) return "only one game"
    if (!bugShown && toggle() !== "shown") return "nothing to show"
    listOpen = !listOpen
    listAlert = false
    if (listOpen) trayOpen = false
    return listOpen ? "list open" : "list closed"
  }

  function select(id) {
    if (demoActive) return false
    if (!feed.select(id)) return false
    delete dismissed[id]
    popped = false
    hold = ""
    listOpen = false
    listAlert = false
    sync()
    showBug("game")
    return true
  }

  // ---- Following the feed ------------------------------------------------

  Connections {
    target: root.feed
    function onUpdated() { root.sync(); root.puckDrop() }
    // Later, so a game that just ended can be put on hold first.
    function onCurrentIdChanged() { Qt.callLater(root.sync) }
    function onGoal(reading, sides) { root.scored(reading, sides) }
    function onFinished(reading) { root.ended(reading) }
    function onStarted(reading) { if (root.telling("notifyStart") && root.favorites(reading)) root.notice("start", reading, "") }
    function onNowChanged() { root.soon() }
  }

  // ---- Notifications -----------------------------------------------------

  function telling(key) { return !demoActive && config.notifications && config[key] }
  function favorites(r) { return isFavorite(r.away.abbrev) || isFavorite(r.home.abbrev) }

  property var soonTold: ({})
  function soon() {
    if (!telling("notifySoon")) return
    League.soon(feed.games, config.favorites, feed.now).forEach(function(g) {
      if (soonTold[g.id]) return
      soonTold[g.id] = true
      notice("soon", g, "")
    })
  }

  function tellGoals(r, sides) {
    // A game over with the goal says it all in the final.
    if (Model.isFinal(r.state) && telling("notifyFinal")) return
    sides.forEach(function(s) {
      if (isFavorite(r[s].abbrev)) { if (telling("notifyGoals")) notice("goal", r, s) }
      else if (favorites(r) && telling("notifyAgainst")) notice("against", r, s)
    })
  }

  function sync() {
    if (demoActive) return
    var id = hold || feed.currentId
    var r = id ? feed.readings[id] : null
    if (r) { if (r !== live) setGame(r); return }
    // Called off, or no longer a team of ours.
    if (live && !Model.isFinal(live.state) && !id) {
      live = null
      if (bugShown && bugMode === "game") hideBug()
    }
  }

  function puckDrop() {
    if (demoActive || !config.showAtPuckDrop) return
    feed.activeGames.forEach(function(g) {
      if (!Model.isLive(g.state) || autoShown[g.id] || !feed.readings[g.id]) return
      if (!isFavorite(g.away) && !isFavorite(g.home)) return
      autoShown[g.id] = true
      if (dismissed[g.id]) return
      if (g.id === feed.currentId && !hold) { popped = false; if (!bugShown || peeking || bugMode === "next") showBug("game") }
      else if (!bugShown) popUp(g.id, 12000)
      else listAlert = true
    })
  }

  function scored(r, sides) {
    if (demoActive) return
    tellGoals(r, sides)
    var ours = sides.filter(function(s) { return isTracked(r[s].abbrev) })
    var fav = sides.filter(function(s) { return isFavorite(r[s].abbrev) })
    if (ours.length) flash()
    if (fav.length && !bugShown && config.showGoals) popUp(r.id, 12000)
    if (bugShown && bugMode === "game" && live && live.id === r.id) {
      var side = fav[0] || ours[0] || sides[0]
      goalLater.side = side
      goalLater.big = ours.indexOf(side) >= 0
      goalLater.both = sides.length > 1
      goalLater.restart()
    } else if (ours.length) {
      listAlert = true
    }
  }

  // The final horn. The game sits a minute and a half. A favorite's win comes
  // out even if the scorebug was put away.
  function ended(r) {
    if (demoActive) return
    var side = r.home.score > r.away.score ? "home" : "away"
    var winner = r[side].abbrev
    if (telling("notifyFinal") && favorites(r)) notice("final", r, side)
    var showing = bugShown && bugMode === "game" && !!live && live.id === r.id
    if (showing) {
      hold = r.id
      sync()
      showBug("game", finalHold)
    } else if (!bugShown && isFavorite(winner) && config.celebrateWins) {
      popUp(r.id, finalHold)
      showing = true
    }
    if (!isTracked(winner)) return
    flash()
    if (showing && config.celebrateWins) {
      winLater.side = side
      winLater.abbrev = winner
      winLater.restart()
    } else if (bugShown && !showing) {
      listAlert = true
    }
  }

  function flash() { goalFlash = true; flashTimer.restart() }

  Timer { id: flashTimer; interval: 8000; onTriggered: root.goalFlash = false }
  // A moment for the new score to land. The win waits its turn behind an
  // overtime goal, so it comes second.
  Timer {
    id: goalLater
    property string side: ""
    property bool big: false
    property bool both: false
    interval: 250
    onTriggered: root.celebrate(side, big, both)
  }
  Timer {
    id: winLater
    property string side: ""
    property string abbrev: ""
    interval: 350
    onTriggered: root.celebrateWin(side, abbrev)
  }

  // ---- Clock -------------------------------------------------------------

  property real clockBase: 0
  property real ppBase: -1
  property real clockStamp: 0
  // Seconds the intermission clock is behind the API; run fast to absorb it.
  property real clockDebt: 0
  property real clockSeconds: 0
  property real ppSeconds: -1
  property real tickNow: Date.now()

  // The API says running: false in intermission, but the break still counts.
  function counting(g) { return !!g && Model.isLive(g.state) && (g.running || g.intermission) }

  function tick() {
    tickNow = Date.now()
    var g = live
    if (!g) return
    var elapsed = counting(g) ? (tickNow - clockStamp) / 1000 : 0
    // Run at 1.5x until any intermission catch-up is absorbed.
    var catchUp = Math.min(clockDebt, elapsed * 0.5)
    clockSeconds = Math.max(0, clockBase - elapsed - catchUp)
    ppSeconds = ppBase >= 0 ? Math.max(0, ppBase - elapsed) : -1
  }

  Timer {
    interval: 200; repeat: true
    running: root.bugShown && (root.counting(root.live) || root.listOpen)
    onTriggered: root.tick()
  }

  function setGame(g) {
    var prev = live
    tick()
    var localClock = clockSeconds, localPp = ppSeconds
    // Same stretch of clock (same period, still in or out of intermission,
    // still counting): keep the smooth local countdown unless the API says it
    // has drifted. Anything else snaps straight to the API.
    var same = !!prev && prev.id === g.id && counting(prev) && counting(g)
      && prev.period === g.period && prev.intermission === g.intermission
    // A reading taken a while ago (switching games) has run on since.
    var age = g.taken && counting(g) ? Math.max(0, Math.min(60, (Date.now() - g.taken) / 1000)) : 0
    var apiClock = Math.max(0, g.seconds - age)
    var apiPp = g.situation && g.situation.seconds >= 0 ? Math.max(0, g.situation.seconds - age) : -1
    live = g
    clockDebt = 0
    if (same && g.intermission) {
      // The intermission timer only runs down. The API is cached for up to
      // ~20s, so a reading above the local clock is just stale: ignore it
      // unless it's far off (the break was really extended). A reading below
      // means the local clock is behind: catch up gradually, not in a jump.
      var diff = apiClock - localClock
      clockBase = diff > 60 ? apiClock : localClock
      if (diff < 0) clockDebt = -diff
    } else {
      clockBase = same && Math.abs(localClock - apiClock) < 2 ? localClock : apiClock
    }
    ppBase = same && apiPp >= 0 && localPp >= 0 && Math.abs(localPp - apiPp) < 2 ? localPp : apiPp
    clockStamp = Date.now()
    tick()
  }

  // ---- Demo ----------------------------------------------------------------

  Timer {
    id: demoWin
    property var game: null
    interval: 2000
    onTriggered: {
      if (!root.demoActive) return
      root.demoBoard = Demo.board(game, Date.now())
      root.setGame(game)
      root.showBug("game", 90000)
      root.flash()
      winLater.side = "home"
      winLater.abbrev = "CAR"
      winLater.restart()
    }
  }

  // A new game each time, so nothing carries over from the last one.
  property int demos: 0
  function demoGame(name) {
    var g = Demo.game(name)
    if (g) g.id = String(2099020000 + demos)
    return g
  }

  function demo(name) {
    demoWin.stop()
    if (name === "off") { if (demoActive) live = null; hideBug(); return "ok" }
    if (name === "next") { demoActive = false; showBug("next", 10000); return nextGame ? "ok" : "no next game" }
    demos = demos % 900 + 1
    var g = demoGame(name === "win" ? "horn" : name)
    if (!g) return "one of: " + Demo.NAMES.join(" ")
    demoActive = true
    hold = ""
    listAlert = name === "alert"
    demoBoard = Demo.board(g, Date.now())
    trayOpen = false
    listOpen = name === "list"
    if (/^goal|^overturn/.test(name)) {
      setGame(demoGame("live"))
      showBug("game")
      setGame(g)
      if (name !== "overturn") {
        goalLater.side = name === "goalaway" ? "away" : "home"
        goalLater.big = name !== "goalaway"
        goalLater.both = name === "goalboth"
        goalLater.restart()
        if (goalLater.big) flash()
      }
      return "ok"
    }
    setGame(g)
    showBug("game")
    if (name === "win") { demoWin.game = demoGame("won"); demoWin.restart() }
    return "ok"
  }
}
