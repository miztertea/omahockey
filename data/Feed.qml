import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "Cache.js" as Cache
import "Usage.js" as Usage
import "Details.js" as Details
import "Game.js" as Game
import "Milestones.js" as Milestones
import "Playoffs.js" as Playoffs
import "Reply.js" as Reply
import "Schedule.js" as Schedule
import "Season.js" as Season
import "Standings.js" as Standings
import "Teams.js" as Teams
import "Throwbacks.js" as Throwbacks
import "Videos.js" as Videos
import "../lib/Settings.js" as Settings
import "../lib/Paths.js" as Paths

// Everything OmaHockey knows about the league.
//
// All of it comes from the NHL, as often as the settings say, and a few requests
// at a time: see Traffic.qml. The standings are also read after a followed game.
// While a followed game is on, its play-by-play as each new copy is published;
// when several are, one request for the scores covers the rest. The one on the
// radio has its play-by-play read too. More about a
// game, a player or a team only while somebody has it open, and who's close to
// a milestone every 3 hours: see Almanac.qml.
// Nothing is fetched until a team or a game is picked or somebody looks at the
// schedule. With autoRefresh off, only what somebody has open is kept up to date.
//
// The league, its logos and its pictures are kept in cacheDir, so there's
// something to show at login before the network is up.
Item {
  id: root

  property var settings: ({})

  // The tests point these elsewhere, and hurry the beat.
  property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
    + "/omarchy/miztertea.omahockey"
  property string api: "https://api-web.nhle.com/v1/"
  property string videoApi: "https://forge-dapi.d3.nhle.com/v2/content/en-us/videos"
  property string logoBase: "https://assets.nhle.com/logos/nhl/svg/"
  property string protocols: "=https"
  property int beat: 10000

  readonly property var config: Settings.read(settings)
  readonly property bool following: config.teams.length > 0 || Object.keys(config.games).length > 0
  // The scorebug or the panel is up. They, the league's pages and the radio are
  // kept going, whatever autoRefresh says: that's for when they're not.
  property bool onScreen: false
  readonly property bool updating: config.autoRefresh || onScreen || browsing || listening !== ""
  readonly property bool needed: following || browsing || listening !== ""

  property var schedule: []
  property var readings: ({})   // by game id, the latest from either live feed
  property var calls: ({})      // by game id, its play-by-play: kept for the next look at it
  property var horns: ({})      // by game id, when it ended, if we were there for it
  property bool browsing: false // somebody is looking at the whole schedule
  property var others: ({})     // and what that takes: readings of everybody else's games
  property var standings: []    // every team, see Standings.js
  property var playoffs: null   // see Playoffs.js
  property var savedLogos: ({}) // the ones on disk, by name
  property string pinned: ""    // the game picked by hand
  property string guest: ""     // and somebody else's, followed while it's up
  property string listening: "" // the game on the radio, or on its page
  property string watching: ""  // the game that's open, if any
  property alias person: books.person   // and the player and team, see Almanac.qml
  property alias club: books.club
  property string hinted: ""
  readonly property var details: about.value    // about that one, see Details.js
  property var videos: null     // { game } of it, or { away, home } before, see Videos.js
  readonly property alias season: book  // all of it, for the calendar
  readonly property alias almanac: books
  readonly property alias album: pictures
  readonly property alias storage: disk
  readonly property alias traffic: line
  property real now: Date.now()

  readonly property var records: Standings.records(standings)
  readonly property var games: Schedule.withReadings(schedule, Object.assign({}, others, readings))
  readonly property var activeGames: Schedule.active(games, config, now)
  readonly property var nextGames: Schedule.upcoming(games, config, now)
  readonly property var results: Schedule.results(games, config)
  readonly property var leagueGames: Schedule.around(games, config, now)
  readonly property var finals: Schedule.finals(games, config, now)
  // Its score is still worth a look, for as long as the settings say.
  function isJustOver(game) { return Schedule.isJustOver(game, horns[game.id], config.barFinal, now) }
  // The game for the scorebug: the one picked, while it's on, or the top one.
  readonly property var current: games.find(g => g.id === guest && Schedule.isOn(g, now))
    ?? activeGames.find(g => g.id === pinned) ?? activeGames[0] ?? null
  readonly property string currentId: current?.id ?? ""

  // The puck has dropped, overtime is on, or the horn has gone, as it happened.
  signal started(var game)
  signal overtime(var game)
  signal period(var game)               // the second or the third
  signal powerPlay(var game, string side)
  signal finished(var game)
  // sides: "away", "home" or both, if they scored between two readings.
  signal goal(var game, var sides)
  // A player has reached a round number, see Milestones.js.
  signal milestone(var game, var feat)
  // Anything else that happened, see moments in Game.js, or a game that's off.
  signal moment(var game, string kind, string side, var about)
  // After every round of readings: after finished and before goal, so the
  // scorebug can hold on to a game that just ended, and has the new score up
  // by the time the goal is celebrated.
  signal updated()

  // Whether it's on. If not it can still be looked at.
  function select(id) {
    const game = find(id)
    guest = game && !Schedule.isFollowed(game, config) ? id : ""
    if (activeGames.some(g => g.id === id)) pinned = id
    return currentId === id
  }
  // Any that's known, also from the calendar's far end.
  function find(id) { return games.find(g => g.id === id) ?? book.games.find(g => g.id === id) ?? null }
  // What was read of a guest gets old once it's gone.
  onGuestChanged: dropOldReadings()
  // Once whoever changed it is done: the radio's page goes by the readings.
  onListeningChanged: Qt.callLater(dropOldReadings)

  // All about a game that's over, once: it's asked for after a restart, or when
  // only its score was followed.
  function look(id) {
    lookFetch.wanted = id
    if (lookFetch.running) return
    lookFetch.game = id
    lookFetch.get(api + "gamecenter/" + id + "/play-by-play")
  }
  Ask {
    id: lookFetch
    property string game: ""
    property string wanted: ""          // by whoever asked last
    onDone: output => {
      const reading = Game.parsePlayByPlay(output)
      if (reading) {
        // It's over: what was still to come up is older.
        root.waiting = root.waiting.filter(({ id }) => id !== reading.id)
        root.put([Object.assign(reading, { feed: "game", taken: tick() })])
      }
      if (wanted !== game) root.look(wanted)
      else if (!reading) root.lookFailed()
    }
  }
  signal lookFailed()

  // What a team wears, in its own era or everybody's: { logo, primary, accent }.
  function eraOf(abbrev) { return config.ownLogos[abbrev] ?? config.logos }
  function kit(abbrev, era = eraOf(abbrev)) {
    const { file, primary, accent } = Throwbacks.kit(abbrev, era)
    return { logo: file && logoOf("nhl/" + file), primary, accent }
  }

  // A game for a list, with the latest there is about it: see Schedule.line.
  function lineOf(game) { return Schedule.line(game, readings[game.id] ?? others[game.id]) }

  // What to say where there's nothing: that there isn't any, once that's known.
  function whyEmpty(isKnown, none) { return isKnown ? none : line.lost ? "unreachable" : "loading" }

  // The same as kit for a team of another year, see Springs.js.
  function oldKit({ logo, primary, accent }) {
    return { logo: logoOf(logo), primary, accent }
  }

  function refresh() {
    if (!needed) return
    now = Date.now()
    book.fetchNow()
    fetchStandings()
    liveGames.forEach(game => game.fetch())
    fetchScores()
  }

  Almanac {
    id: books
    api: root.api; cacheDir: root.cacheDir; traffic: line; minutes: root.config.everyPages
    teams: root.likely ? [root.likely.away, root.likely.home] : []
    hinted: root.config.autoRefresh ? root.hinted : ""
    counting: root.ready && root.config.autoRefresh && root.config.teams.length > 0
    playing: root.activeGames.length > 0
    ahead: root.watching && root.details?.id === root.watching && !root.details.started ? root.details : null
  }

  Album {
    id: pictures
    cacheDir: root.cacheDir; traffic: line
    onSavedChanged: disk.tidy()
  }

  Storage {
    id: disk
    cacheDir: root.cacheDir
    limit: root.config.cacheLimit; days: root.config.cacheDays
    onDropped: names => pictures.drop(names)
    onCleared: {
      root.savedLogos = {}
      line.log = []
      wantedFetch.asked = {}
      pictures.forget()
      root.fetchLogos()
      root.refresh()
    }
  }

  // ---- When ----------------------------------------------------------------

  property bool ready: false
  property real standingsDue: 0
  property real logosDue: 0

  readonly property int minute: 60000
  readonly property int hour: 60 * minute

  // One timer against the wall clock, so waking from suspend catches up on the
  // next beat instead of waiting out a long one.
  Timer {
    interval: root.current ? root.beat : root.minute
    repeat: true
    running: root.ready && root.needed
    onTriggered: root.pulse()
  }

  function pulse() {
    now = Date.now()
    if (!updating || !needed) return
    book.step(!activeGames.length)
    if (now >= standingsDue) fetchStandings(standings.length ? Traffic.Quiet : Traffic.Open)
    if (now >= logosDue) fetchLogos()
    // The live feeds time themselves, once there's been a first look.
    liveGames.filter(game => !game.timed).forEach(game => game.fetch())
    if (!scoresTimer.running) fetchScores()
  }

  readonly property string logosKey: logoNames.join()
  onLogosKeyChanged: { logosDue = 0; if (ready) Qt.callLater(pulse) }
  readonly property string followKey: config.teams.concat(Object.keys(config.games)).join()
  onFollowKeyChanged: if (ready) Qt.callLater(pulse)
  onNeededChanged: if (ready) Qt.callLater(pulse)
  onUpdatingChanged: if (ready) Qt.callLater(pulse)

  Component.onCompleted: {
    line.log = Usage.read(usageFile.text(), Date.now())
    const saved = Cache.read(cacheFile.text(), Date.now())
    if (saved) {
      schedule = book.saved = saved.games
      standings = saved.standings
      playoffs = saved.playoffs
    }
    ready = true
    onDisk.run(["sh", logosScript, cacheDir, "", ""])
    pulse()
  }

  // ---- How -----------------------------------------------------------------

  Traffic {
    id: line
    protocols: root.protocols; beat: root.beat
    onLogChanged: if (!usageTimer.running) usageTimer.start()
  }
  // Written down once a minute at most.
  Timer { id: usageTimer; interval: 6 * root.beat; onTriggered: usageFile.setText(Usage.write(line.log)) }
  FileView {
    id: usageFile
    path: root.cacheDir + "/usage.json"
    blockLoading: true
    printErrors: false
  }
  component Ask: Fetch { traffic: line }

  // ---- Schedule ------------------------------------------------------------

  Fixtures {
    id: book
    api: root.api; cacheDir: root.cacheDir; traffic: line; minutes: root.config.everySchedule
    onReady: root.pulse()
    onArrived: { root.now = Date.now(); root.settle() }
    onSettled: {
      root.findLost()
      root.dropOldReadings()
      root.save()
    }
  }

  // For the lists: what's near, and the games followed for themselves.
  function settle() {
    const [from, until] = Season.near(book.known, book.today)
    const before = schedule
    const beyond = schedule.filter(({ id, day }) => config.games[id] && !book.knows(day))
    schedule = Schedule.join([beyond, book.games.filter(({ id, day }) =>
      config.games[id] || day >= from && day < until)])
    Schedule.newlyOff(before, schedule, now).forEach(game => moment(game, "off", "", ""))
  }
  // One that isn't on its day any more has moved: the league knows where to.
  function findLost() {
    lostFetch.ids = Object.keys(config.games).filter(id => config.games[id] && !schedule.some(g => g.id === id))
    lostFetch.next()
  }
  // Somebody follows it now: it's to stay known.
  function keep(game) {
    if (schedule.some(g => g.id === game.id)) return
    schedule = Schedule.join([schedule, [game]])
    save()
  }
  Ask {
    id: lostFetch
    rank: Traffic.Quiet
    property var ids: []
    function next() { if (!running && ids.length) get(root.api + "gamecenter/" + ids.shift() + "/landing") }
    onDone: output => {
      const game = Schedule.parseGame(output)
      if (game) root.keep(game)
      next()
    }
  }

  // ---- Standings and playoffs ----------------------------------------------

  property real standingsAt: 0

  function fetchStandings(rank = Traffic.Open) {
    if (standingsFetch.sent) return
    standingsDue = Date.now() + 10 * minute
    standingsFetch.rank = bracketFetch.rank = rank
    standingsFetch.get(api + "standings/now")
  }

  // For whoever is looking at the table or the bracket.
  function freshenStandings() { if (Date.now() - standingsAt > 5 * minute - 5000) fetchStandings() }

  Ask {
    id: standingsFetch
    onDone: output => {
      const latest = Standings.parse(output)
      if (!latest) return
      root.standings = latest.teams
      root.standingsAt = Date.now()
      root.standingsDue = root.standingsAt + root.config.everyStandings * root.minute
      root.save()
      // Kept until the bracket is here too, so the two always match.
      if (!latest.year || bracketFetch.running) return
      bracketFetch.season = latest
      bracketFetch.get(root.api + "playoff-bracket/" + latest.year)
    }
  }

  Ask {
    id: bracketFetch
    property var season: null
    onDone: output => {
      const { year, clinched, over } = season
      const series = Playoffs.parse(output)
      if (!series) {
        // Again in an hour at most, or when somebody looks. Meanwhile a new
        // season doesn't show the last one's.
        root.standingsDue = Math.min(root.standingsDue, Date.now() + root.hour)
        root.standingsAt = 0
        if (root.playoffs && root.playoffs.year === year) return
      }
      root.playoffs = { year, clinched, over, series: series ?? {} }
      root.save()
    }
  }

  // ---- Live games ----------------------------------------------------------

  // The one on the scorebug, and the one on the radio if that's another.
  readonly property list<LiveGame> liveGames: [
    LiveGame { game: root.currentId },
    LiveGame { game: root.listening === root.currentId ? "" : root.listening }
  ]
  component LiveGame: Item {
    id: live
    property string game: ""
    readonly property alias timed: timer.running
    // A new one doesn't wait for the next beat.
    onGameChanged: if (root.ready && root.updating) Qt.callLater(fetch)

    function fetch() {
      if (!game || ask.running || Game.isFinal(root.readings[game]?.state)) return
      ask.game = game
      ask.get(root.api + "gamecenter/" + game + "/play-by-play", Reply.HEADERS)
    }
    PublishTimer { id: timer; beat: root.beat; onDue: if (root.updating) live.fetch() }
    Ask {
      id: ask
      rank: Traffic.Live
      property string game: ""
      onDone: output => {
        const reply = Reply.parse(output, Date.now())
        const isNews = timer.heard(reply)
        // Another game was put up meanwhile.
        if (game !== live.game) timer.interval = 1
        const reading = isNews ? Game.parsePlayByPlay(reply.body) : null
        if (reading) root.receive([reading], "game", reply.at)
      }
    }
  }
  function isRead(game) { return game.id === currentId || game.id === listening }

  PublishTimer {
    id: scoresTimer
    beat: root.beat
    fallback: 2 * root.beat
    onDue: if (root.updating) root.fetchScores()
  }

  // The other games on now. The league files a game under its own day, which
  // near midnight isn't always ours; two days at once take turns.
  function fetchScores() {
    if (scoresFetch.running) return
    const looked = browsing ? leagueGames.filter(g => Schedule.isOn(g, Date.now())) : []
    const days = [...new Set(activeGames.concat(looked).filter(g => !isRead(g)).map(g => g.day))]
    if (!days.length) return
    scoresFetch.turn++
    scoresFetch.get(api + "score/" + days[scoresFetch.turn % days.length], Reply.HEADERS)
  }

  Ask {
    id: scoresFetch
    rank: Traffic.Live
    property int turn: 0
    onDone: output => {
      const reply = Reply.parse(output, Date.now())
      const scores = scoresTimer.heard(reply) ? Game.parseScores(reply.body) : null
      if (scores) root.receive(scores, "scores", reply.at)
    }
  }

  onBrowsingChanged: if (browsing) fetchScores()

  // ---- The delay -----------------------------------------------------------

  // Readings wait here until they're as old as the delay, and taken is when
  // that is. So the clock knows what's coming, see Game.plan, and a goal or
  // penalty can go up as soon as the clock stands where it was.
  readonly property int delay: config.delay * 1000
  property var waiting: []
  // By game, what each copy said about its clock, see Game.addReading.
  property var tapes: ({})

  // All of it by the whole second. That's when the clocks on the screen tick, so
  // what they show never changes in between, and when the league publishes.
  function tick() { return Math.floor(Date.now() / 1000) * 1000 }

  // at is when they were published.
  function receive(list, feed, at) {
    list.forEach(game => {
      game.feed = feed
      game.taken = at + delay
      const waits = waiting.filter(({ id }) => id === game.id)
      Game.holdOvertime(waits[waits.length - 1] ?? readings[game.id] ?? others[game.id], game)
      if (Game.isLive(game.state) && !game.intermission) {
        tapes[game.id] = Game.addReading(tapes[game.id] ?? [], game, at)
      }
    })
    // Not with nothing to show meanwhile, or no play-by-play.
    const isMissing = ({ id }) => !(feed === "game" ? readings[id]?.feed === feed : readings[id] ?? others[id])
    const first = list.filter(isMissing), rest = list.filter(game => !first.includes(game))
    waiting = waiting.concat(rest)
    if (first.length) put(first)
    if (delay && rest.length) {
      readings = timed(readings)
      others = timed(others)
      updated()
    }
    release.set()
  }

  // Readings by id, with their clocks going by what has come in.
  function timed(shown, isNew = false) {
    const at = tick(), result = {}
    Object.keys(shown).forEach(id => {
      const game = shown[id], clock = Game.plan(tapes[id] ?? [], isNew ? null : game, game, delay, at)
      result[id] = Object.assign({}, game, { clock })
    })
    return result
  }

  // On the screen, their clocks going on from the last ones.
  function put(list) {
    const at = tick(), fresh = {}
    // Those with a play-by-play have the better feed. Both are due at once, so
    // the scores are left out first, or they'd take its place.
    list.filter(game => game.feed === "game" || !isRead(game)).forEach(game => {
      const previous = readings[game.id] ?? others[game.id]
      game.clock = Game.plan(tapes[game.id] ?? [], previous, game, delay, at)
      Game.fitSituation(previous, game, at)
      fresh[game.id] = game
    })
    take(Object.values(fresh))
    if (browsing) others = Object.assign({}, others, fresh)
  }

  function isDue(game, at) { return Game.isDue(game, readings[game.id] ?? others[game.id], at) }

  // Goes off when the next one is as old as the delay, or a clock that one waits for comes to stand.
  Timer {
    id: release
    property real at: 0
    function set() {
      if (!root.waiting.length) return
      const now = root.tick(), times = root.waiting.map(game => {
        const shown = root.readings[game.id] ?? root.others[game.id]
        return root.isDue(game, now) ? now : Math.min(game.taken, shown ? Game.standsAt(shown, now) : Infinity)
      })
      const due = Math.max(Math.min(...times), now + 1000)
      // One that came in just as it was time doesn't put it off.
      at = running ? Math.min(at, due) : due
      interval = Math.max(1, at - Date.now())
      restart()
    }
    onTriggered: {
      const at = Date.now(), due = root.waiting.filter(game => root.isDue(game, at))
      // What's older than one that goes up has had its turn.
      root.waiting = root.waiting.filter(game => !due.some(up => up.id === game.id && game.taken <= up.taken))
      if (due.length) root.put(due)
      set()
    }
  }

  // Moved while a game is on: what's waiting moves along, and stays in order.
  property int lastDelay: delay
  onDelayChanged: {
    const moved = delay - lastDelay
    const all = waiting.concat(Object.values(readings), Object.values(others))
    new Set(all).forEach(game => { game.taken += moved })
    lastDelay = delay
    // At once, not only from the next stop.
    readings = timed(readings, true)
    others = timed(others, true)
    updated()
    release.set()
  }

  // New readings, each with the feed it's from.
  function take(list) {
    const latest = Object.assign({}, readings), heard = {}
    schedule.filter(({ id }) => calls[id]).forEach(({ id }) => { heard[id] = calls[id] })
    const starts = [], periods = [], overtimes = [], powerPlays = [], ends = [], goals = [], feats = []
    const rest = []
    list.filter(isWanted).forEach(game => {
      const previous = latest[game.id], { feed } = game
      if (Game.isStale(previous, game)) return
      game.powerPlay = Game.powerPlay(previous, game)
      if (Game.isPowerPlayOver(game)) game.situation = null
      latest[game.id] = game
      if (game.plays) heard[game.id] = game.plays
      if (!previous) return
      const sides = Game.goalsBetween(previous, game)
      if (sides.length) goals.push({ game, sides })
      // The scores don't say who, or how many are on the ice.
      if (feed === "game" && previous.feed === feed) {
        Milestones.reached(books.milestones, books.milestonesAt, previous, game)
          .forEach(feat => feats.push({ game, feat }))
        const side = Game.wentOnPowerPlay(previous, game)
        if (side) powerPlays.push({ game, side })
      }
      if (Game.isAhead(previous.state) && Game.isLive(game.state)) starts.push(game)
      Game.moments(previous, game).forEach(what => rest.push({ game, what }))
      if (Game.startedPeriod(previous, game)) periods.push(game)
      if (Game.wentToOvertime(previous, game)) overtimes.push(game)
      if (!Game.isFinal(previous.state) && Game.isFinal(game.state)) ends.push(game)
    })
    now = Date.now()
    calls = heard
    readings = latest
    if (ends.length) horns = ends.reduce((all, { id }) => Object.assign(all, { [id]: now }), Object.assign({}, horns))
    ends.forEach(game => finished(game))
    updated()
    starts.forEach(game => started(game))
    periods.forEach(game => period(game))
    overtimes.forEach(game => overtime(game))
    powerPlays.forEach(({ game, side }) => powerPlay(game, side))
    goals.forEach(({ game, sides }) => goal(game, sides))
    feats.forEach(({ game, feat }) => milestone(game, feat))
    rest.forEach(({ game, what }) => moment(game, what.kind, what.side, what.about))
    // The league needs a few minutes to post the result.
    if (ends.length) standingsDue = Math.min(standingsDue, now + 5 * minute)
  }

  function isWanted(game) { return game.id === guest || game.id === listening || Schedule.isFollowed(game, config) }

  function dropOldReadings() {
    const kept = {}
    schedule.filter(game => readings[game.id] && isWanted(game))
      .forEach(({ id }) => { kept[id] = readings[id] })
    readings = kept
    const taped = {}
    Object.keys(tapes).filter(id => kept[id] || others[id]).forEach(id => { taped[id] = tapes[id] })
    tapes = taped
  }

  // ---- The open game -------------------------------------------------------

  // Kept when it closes, to have something at once the next time.
  property string opened: ""
  onWatchingChanged: {
    if (!watching) return
    if (opened !== watching) videos = null
    opened = watching
    Qt.callLater(freshenVideos)
  }
  onVideosChanged: Qt.callLater(freshenVideos)
  onDetailsChanged: Qt.callLater(freshenVideos)

  // The scorebug's game, or the next: its page and both teams' are there before
  // somebody opens them.
  readonly property var likely: ready && config.autoRefresh ? current ?? nextGames[0] ?? null : null
  readonly property real began: {
    // Its numbers from before it started are of no use once it's going.
    const at = likely && Game.isLive(likely.state) ? Date.parse(likely.start) + 10 * minute : 0
    return at < now ? at : 0
  }

  Lookup {
    id: about
    topic: root.opened
    open: root.watching !== ""
    early: root.likely ? [root.likely.id] : []
    earlySince: root.began
    file: root.cacheDir + "/pages/game-"
    traffic: line
    retry: root.beat
    minutes: root.activeGames.concat(root.current ?? []).some(g => g.id === root.watching) ? root.config.everyStats : 5
    // The league has it in two halves.
    pages: id => ["landing", "right-rail"].map(half => root.api + "gamecenter/" + id + "/" + half)
    read: Details.parse
  }
  Timer {
    // Somebody is waiting for what didn't come.
    interval: root.beat; repeat: true
    running: root.watching !== "" && !root.videos
    onTriggered: root.freshenVideos()
  }

  // The league takes minutes to cut one.
  property real videosDue: 0
  function freshenVideos() {
    if (watching && details && (!videos || !!videos.game !== details.started || Date.now() >= videosDue)) fetchVideos()
  }

  // Before the game there are none of it yet, but of both teams' last ones.
  function fetchVideos() {
    if (videosFetch.running) return
    const { id, started, teams } = details
    videosFetch.game = id
    videosFetch.found = {}
    videosFetch.tags = started ? { game: "gameid-" + id }
      : { away: "teamid-" + teams.away.id, home: "teamid-" + teams.home.id }
    videosFetch.next()
  }

  Ask {
    id: videosFetch
    property string game: ""
    property var tags: ({})
    property var found: ({})
    readonly property string wanted: Object.keys(tags).find(key => !found[key]) ?? ""
    function next() { get(root.videoApi + "?$limit=50&tags.slug=" + tags[wanted]) }
    onDone: output => {
      const latest = Videos.parse(output)
      if (!latest || game !== root.watching) return
      found = Object.assign({}, found, { [wanted]: latest })
      if (wanted) next()
      else { root.videos = found; root.videosDue = Date.now() + root.config.everyVideos * root.minute - 5000 }
    }
  }

  // ---- Logos and cache -----------------------------------------------------

  readonly property var logoNames: Teams.TEAMS.map(({ abbrev }) => Throwbacks.kit(abbrev, eraOf(abbrev)).file)

  onSavedLogosChanged: disk.tidy()

  readonly property string logosScript: Paths.of(Qt.resolvedUrl("logos.sh"))
  function fetchLogos() {
    if (logosFetch.running) return
    logosDue = Date.now() + 10 * minute
    logosFetch.enqueue(["sh", logosScript, cacheDir, logoBase, protocols].concat(logoNames), 0)
  }

  function readLogos(output) {
    const saved = {}
    output.split("\n").filter(Boolean).forEach(name => { saved[name] = true })
    // Whoever shows one looks again when they change.
    if (Object.keys(saved).join() !== Object.keys(savedLogos).join()) savedLogos = saved
    return saved
  }

  // At once, whatever has to be fetched. If that was faster, it knows better.
  Fetch { id: onDisk; onDone: output => { if (!Object.keys(root.savedLogos).length) root.readLogos(output) } }
  Ask {
    id: logosFetch
    rank: Traffic.Picture
    onDone: output => {
      const saved = root.readLogos(output)
      if (root.logoNames.every(name => saved[name])) root.logosDue = Date.now() + 24 * root.hour
      wantedFetch.next()
    }
  }

  // The copy on disk of one, such as "nhl/CAR", "nhl/HFD_19791980-19911992", or
  // one from a league that's no more. Until it's there it's "", and on its way.
  function logoOf(logo) {
    const file = fileOf(logo)
    if (savedLogos[file]) return Util.fileUrl(cacheDir + "/logos/" + file + ".svg")
    if (logo && !wantedFetch.asked[logo]) {
      wantedFetch.asked[logo] = true
      wantedFetch.waiting.push(logo)
      Qt.callLater(wantedFetch.next)
    }
    return ""
  }
  function fileOf(logo) { return logo.replace(/^.*\//, "") }
  Ask {
    id: wantedFetch
    rank: Traffic.Picture
    property var asked: ({})
    property var waiting: []
    property var asking: []
    function next() {
      if (running || logosFetch.running) return
      const left = waiting.splice(0).filter(logo => !root.savedLogos[root.fileOf(logo)])
      if (!left.length) return
      const league = left[0].split("/")[0] + "/", isIts = logo => logo.startsWith(league)
      asking = left.filter(isIts)
      waiting.push(...left.filter(logo => !isIts(logo)))
      const names = asking.map(logo => logo.replace(league, ""))
      enqueue(["sh", root.logosScript, root.cacheDir, root.logoBase.replace("nhl/", league), root.protocols]
        .concat(names), 0)
    }
    onDone: output => {
      const saved = root.readLogos(output)
      // What didn't come can be asked for again, the next time somebody looks.
      asking.filter(logo => !saved[root.fileOf(logo)]).forEach(logo => { delete asked[logo] })
      next()
    }
  }

  function save() { saveTimer.restart() }

  Timer {
    id: saveTimer
    interval: 1000
    onTriggered: cacheFile.setText(Cache.write(root.games, root.standings, root.playoffs, Date.now()))
  }
  FileView {
    id: cacheFile
    path: root.cacheDir + "/league.json"
    onSaved: disk.tidy()
    blockLoading: true
    printErrors: false
  }
}
