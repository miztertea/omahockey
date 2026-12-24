import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model
import "League.js" as League
import "Playoffs.js" as Playoffs

// Everything OmaHockey knows about the league, for the scorebug and the bar.
//
// Network, all from the NHL: the league schedule every 30 minutes, records
// every 6 hours and after a tracked game ends, and logos once a month. While
// a tracked game is on, its play-by-play each time the league publishes a new
// copy (see Rhythm); when several are, one scores request covers the others. The playoff bracket
// comes along with the records, and both every 5 minutes while the bracket is
// on screen. Nothing is fetched until a team is picked,
// or in the background when autoRefresh is off, except for that.
//
// The schedule, records, bracket and logos are kept in cacheDir, so there's something
// to show at login before the network is up.
Item {
  id: root

  property var settings: ({})
  property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
    + "/omarchy/miztertea.omahockey"
  // Only the tests point these elsewhere.
  property string api: Model.API
  property string logoBase: Model.LOGO_BASE
  property string protocols: "=https"
  property int beat: 10000

  readonly property var config: League.readSettings(settings)
  readonly property string teamsKey: config.teams.join(",")

  property var schedule: []
  property var records: ({})
  property var readings: ({})   // game id -> latest reading from either feed
  property var playoffs: null   // see Playoffs.js
  property var logos: ({})
  property string pinned: ""
  property real now: Date.now()
  property bool ready: false

  readonly property var games: League.withReadings(schedule, readings)
  readonly property var activeGames: League.active(games, config.teams, now)
  readonly property var current: League.pick(activeGames, pinned)
  readonly property string currentId: current ? current.id : ""
  readonly property var nextGames: League.upcoming(games, config.teams, now, 20)
  readonly property var finals: League.finals(games, config.teams, now)

  // sides: "away", "home" or both. reading: the game after the goal.
  signal goal(var reading, var sides)
  signal finished(var reading)
  // The puck has dropped, seen as it happened.
  signal started(var reading)
  // After every round of readings: after finished, before goal, so the
  // scorebug can hold on to a game that just ended, and has the new score up
  // by the time a goal is celebrated.
  signal updated()

  function select(id) {
    for (var i = 0; i < activeGames.length; i++)
      if (activeGames[i].id === String(id)) { pinned = activeGames[i].id; return true }
    return false
  }

  function logo(abbrev) {
    var a = Model.cleanAbbrev(abbrev)
    if (!a) return ""
    return logos[a] ? "file://" + encodeURI(cacheDir) + "/logos/" + a + ".svg" : logoBase + a + "_dark.svg"
  }

  function refresh() {
    if (!config.teams.length) return
    now = Date.now()
    fetchSchedule()
    fetchRecords()
    fetchGame()
    fetchScores()
  }

  function curl(path) {
    return ["curl", "-fsSL", "--compressed", "--proto", protocols, "--max-time", "9",
      "--max-filesize", String(Model.MAX_BYTES), api + path]
  }

  // With what League.splitReply needs on a line at the end.
  function curlLive(path) {
    return curl(path).concat(["-w", "\\n%header{age}|%header{cache-control}|%header{etag}"])
  }

  // When to look at a live feed again: as its next copy is due. Asking sooner
  // gets the same one, and asking later is late with a goal. Not all at the
  // same instant, for the league's sake.
  //
  // The time left is in whole seconds, and may count from when we asked. So it
  // leans early, and asks once more if that was too soon: leaning late, each
  // look would be a little later than the last, all game long.
  component Rhythm: Timer {
    property string tag: ""
    property bool timed: false    // the last look was at the time set here
    property bool again: false
    signal due()
    onTriggered: { timed = true; due() }

    // Whether the reply is news. fallback: ms, for one that doesn't say.
    function heard(reply, fallback) {
      var same = timed && reply.tag !== "" && reply.tag === tag
      timed = false
      tag = reply.tag
      again = same && !again
      interval = again ? 1000 + root.beat * 0.05
        : reply.left < 0 ? fallback
        // Never in a hurry, whatever the league says.
        : Math.max(root.beat * 0.5, reply.left * 1000 + root.beat * (0.03 + 0.05 * Math.random()))
      restart()
      return !same
    }
  }
  Rhythm { id: gameNext; onDue: if (root.config.autoRefresh) root.fetchGame() }
  Rhythm { id: scoresNext; onDue: if (root.config.autoRefresh) root.fetchScores() }

  // ---- Heartbeat --------------------------------------------------------

  // One timer against the wall clock, so waking from suspend catches up on
  // the next beat instead of waiting out a long timer.
  property real scheduleDue: 0
  property real recordsDue: 0
  property real logosDue: 0
  property int failures: 0

  Timer {
    interval: root.activeGames.length ? root.beat : 60000
    repeat: true
    running: root.ready && root.config.teams.length > 0
    onTriggered: root.pulse()
  }

  function pulse() {
    now = Date.now()
    if (!config.autoRefresh || !config.teams.length) return
    if (now >= scheduleDue) fetchSchedule()
    if (now >= recordsDue) fetchRecords()
    if (now >= logosDue) fetchLogos()
    // These set their own time for the next look, once there's been a first.
    if (!gameNext.running) fetchGame()
    if (!scoresNext.running) fetchScores()
  }

  onTeamsKeyChanged: if (ready) Qt.callLater(pulse)
  // Don't leave a newly shown game waiting for the next beat.
  onCurrentIdChanged: if (ready && currentId && config.autoRefresh) Qt.callLater(fetchGame)

  Component.onCompleted: {
    var saved = League.readCache(cacheFile.text(), Date.now())
    if (saved) {
      schedule = saved.games
      records = saved.records
      playoffs = Playoffs.clean(saved.playoffs)
    }
    ready = true
    pulse()
  }

  // ---- Schedule ---------------------------------------------------------

  property var pages: []

  // Follow the weeks until there's enough ahead to list. A summer or a long
  // break is skipped by the league's own "next" date.
  function fetchSchedule() {
    if (scheduleProc.running) return
    pages = []
    scheduleProc.command = curl("schedule/now")
    scheduleProc.running = true
  }

  function scheduleFailed() {
    failures = Math.min(failures + 1, 8)
    // The heartbeat is a minute, so that's the shortest retry.
    scheduleDue = Date.now() + Math.min(30, Math.pow(2, failures - 1)) * 60000 - 5000
  }

  Process {
    id: scheduleProc
    property string body: ""
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: scheduleProc.body = text }
    onExited: function(code) {
      var week = code === 0 ? League.parseWeek(body) : null
      body = ""
      if (!week) { root.scheduleFailed(); return }
      root.pages = root.pages.concat([week.games])
      if (week.next && root.pages.length < 3) {
        command = root.curl("schedule/" + week.next)
        // A process can't restart itself from inside its own exit.
        Qt.callLater(function() { scheduleProc.running = true })
        return
      }
      root.failures = 0
      root.schedule = League.joinWeeks(root.pages)
      root.pages = []
      root.now = Date.now()
      root.scheduleDue = root.now + 30 * 60000
      root.dropOldReadings()
      root.save()
    }
  }

  // ---- Records ----------------------------------------------------------

  function fetchRecords() {
    if (recordsProc.running) return
    recordsDue = Date.now() + 10 * 60000
    recordsProc.command = curl("standings/now")
    recordsProc.running = true
  }

  Process {
    id: recordsProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var r = Model.parseStandings(text)
        if (!r) return
        root.records = r
        root.recordsDue = Date.now() + 6 * 3600000
        root.recordsAt = Date.now()
        root.takeStandings(Playoffs.parseStandings(text))
        root.save()
      }
    }
  }

  // ---- Playoffs ---------------------------------------------------------

  property real recordsAt: 0

  // For whoever is looking at the bracket.
  function freshenPlayoffs() { if (Date.now() - recordsAt > 5 * 60000 - 5000) fetchRecords() }

  // The new standings wait for the bracket, so the two always match.
  function takeStandings(s) {
    if (!s || bracketProc.running) return
    bracketProc.standings = s
    bracketProc.command = curl("playoff-bracket/" + s.year)
    bracketProc.running = true
  }

  Process {
    id: bracketProc
    property var standings: null
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var series = Playoffs.parseBracket(text), s = bracketProc.standings
        if (!series) {
          // Again in an hour, not six, or when somebody looks. Meanwhile a
          // new season doesn't show the last one's.
          root.recordsDue = Math.min(root.recordsDue, Date.now() + 3600000)
          root.recordsAt = 0
          if (root.playoffs && root.playoffs.year === s.year) return
          series = {}
        }
        root.playoffs = { year: s.year, clinched: s.clinched, over: s.over, series: series }
        root.save()
      }
    }
  }

  // ---- Live games -------------------------------------------------------

  function fetchGame() {
    if (!currentId || gameProc.running) return
    gameProc.game = currentId
    gameProc.command = curlLive("gamecenter/" + currentId + "/play-by-play")
    gameProc.running = true
  }

  Process {
    id: gameProc
    property string game: ""
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var reply = League.splitReply(text)
        var news = gameNext.heard(reply, root.beat)
        // Another game was put up meanwhile.
        if (gameProc.game !== root.currentId) gameNext.interval = 1
        var g = news ? Model.parseLanding(reply.body) : null
        if (g) root.take([g], "game", reply.age)
      }
    }
  }

  // The other games on now. The league files a game under its own day, which
  // near midnight isn't always ours; two days at once take turns.
  function fetchScores() {
    if (scoresProc.running || activeGames.length < 2) return
    var days = []
    activeGames.forEach(function(g) { if (g.id !== currentId && days.indexOf(g.day) < 0) days.push(g.day) })
    if (!days.length) return
    scoresProc.turn++
    scoresProc.command = curlLive("score/" + days[scoresProc.turn % days.length])
    scoresProc.running = true
  }

  Process {
    id: scoresProc
    property int turn: 0
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var reply = League.splitReply(text)
        var list = scoresNext.heard(reply, root.beat * 2) ? League.parseScores(reply.body) : null
        // The one on the scorebug has the better feed.
        if (list) root.take(list.filter(function(s) { return s.id !== root.currentId }), "scores", reply.age)
      }
    }
  }

  // age: how many seconds ago the league took these readings.
  function take(list, feed, age) {
    var next = {}
    for (var id in readings) next[id] = readings[id]
    var goals = [], ends = [], starts = []
    list.forEach(function(s) {
      if (League.rank({ away: s.away.abbrev, home: s.home.abbrev }, config.teams) >= config.teams.length) return
      var prev = next[s.id]
      if (League.isStale(prev, s, !!prev && prev.feed === feed)) return
      s.feed = feed
      s.taken = Date.now() - age * 1000
      next[s.id] = s
      var sides = League.goalsBetween(prev, s)
      if (sides.length) goals.push([s, sides])
      if (prev && Model.isLive(s.state) && !Model.isLive(prev.state) && !Model.isFinal(prev.state)) starts.push(s)
      if (prev && Model.isFinal(s.state) && !Model.isFinal(prev.state)) ends.push(s)
    })
    now = Date.now()
    readings = next
    ends.forEach(function(s) { root.finished(s) })
    updated()
    starts.forEach(function(s) { root.started(s) })
    goals.forEach(function(g) { root.goal(g[0], g[1]) })
    // Give the league a few minutes to post the result.
    if (ends.length) recordsDue = Math.min(recordsDue, now + 5 * 60000)
  }

  function dropOldReadings() {
    var keep = {}
    schedule.forEach(function(g) { if (readings[g.id]) keep[g.id] = readings[g.id] })
    readings = keep
  }

  // ---- Logos and cache --------------------------------------------------

  function fetchLogos() {
    if (logosProc.running) return
    logosDue = Date.now() + 10 * 60000
    logosProc.command = ["sh", Qt.resolvedUrl("scripts/logos.sh").toString().replace(/^file:\/\//, ""),
      cacheDir, logoBase, protocols].concat(League.TEAMS.map(function(t) { return t.abbrev }))
    logosProc.running = true
  }

  Process {
    id: logosProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var have = {}, n = 0
        text.split("\n").forEach(function(line) { if (League.team(line)) { have[line] = true; n++ } })
        root.logos = have
        if (n === League.TEAMS.length) root.logosDue = Date.now() + 24 * 3600000
      }
    }
  }

  function save() { saveLater.restart() }

  Timer { id: saveLater; interval: 1000; onTriggered: if (!cacheDirProc.running) cacheDirProc.running = true }

  Process {
    id: cacheDirProc
    command: ["mkdir", "-p", root.cacheDir]
    onExited: function(code) {
      if (code === 0) cacheFile.setText(League.writeCache(root.games, root.records, Date.now(), root.playoffs))
    }
  }

  FileView {
    id: cacheFile
    path: root.cacheDir + "/league.json"
    blockLoading: true
    printErrors: false
  }
}
