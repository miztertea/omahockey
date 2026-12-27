import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "Cache.js" as Cache
import "Details.js" as Details
import "Game.js" as Game
import "Milestones.js" as Milestones
import "Playoffs.js" as Playoffs
import "Reply.js" as Reply
import "Schedule.js" as Schedule
import "Standings.js" as Standings
import "Teams.js" as Teams
import "Throwbacks.js" as Throwbacks
import "Videos.js" as Videos
import "../lib/Settings.js" as Settings
import "../lib/Paths.js" as Paths

// Everything OmaHockey knows about the league.
//
// All of it comes from the NHL: the schedule every 30 minutes, the standings
// and bracket every 6 hours and after a followed game, and logos once a month.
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
  property var details: null    // about that one, see Details.js
  property var videos: null     // { game } of it, or { away, home } before, see Videos.js
  readonly property alias almanac: books
  readonly property alias album: pictures
  readonly property alias storage: disk
  property real now: Date.now()

  readonly property var records: Standings.records(standings)
  readonly property var games: Schedule.withReadings(schedule, Object.assign({}, others, readings))
  readonly property var activeGames: Schedule.active(games, config, now)
  readonly property var nextGames: Schedule.upcoming(games, config, now)
  readonly property var results: Schedule.results(games, config)
  readonly property var leagueGames: Schedule.around(games, config, now)
  readonly property var finals: Schedule.finals(games, config, now)
  // The game for the scorebug: the one picked, while it's on, or the top one.
  readonly property var current: games.find(g => g.id === guest && Schedule.isOn(g, now))
    ?? activeGames.find(g => g.id === pinned) ?? activeGames[0] ?? null
  readonly property string currentId: current?.id ?? ""

  // The puck has dropped, overtime is on, or the horn has gone, as it happened.
  signal started(var game)
  signal overtime(var game)
  signal finished(var game)
  // sides: "away", "home" or both, if they scored between two readings.
  signal goal(var game, var sides)
  // A player has reached a round number, see Milestones.js.
  signal milestone(var game, var feat)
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
  function find(id) { return games.find(g => g.id === id) ?? further.find(g => g.id === id) ?? null }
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
        root.put([Object.assign(reading, { feed: "game", taken: Date.now() })])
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
    const logo = !file ? "" : savedLogos[file] ? Util.fileUrl(cacheDir + "/logos/" + file + ".svg")
      : logoBase + file + "_dark.svg"
    return { logo, primary, accent }
  }

  // The same for a team of another year, see Springs.js.
  function oldKit({ logo, primary, accent }) {
    const file = logo.replace(/^.*\//, "")
    return { logo: savedLogos[file] ? Util.fileUrl(cacheDir + "/logos/" + file + ".svg") : "", primary, accent }
  }

  function refresh() {
    if (!needed) return
    now = Date.now()
    fetchSchedule()
    fetchStandings()
    liveGames.forEach(game => game.fetch())
    fetchScores()
  }

  Almanac {
    id: books
    api: root.api; protocols: root.protocols
    counting: root.ready && root.config.autoRefresh && root.config.teams.length > 0
    playing: root.activeGames.length > 0
    ahead: root.watching && root.details?.id === root.watching && !root.details.started ? root.details : null
  }

  Album {
    id: pictures
    cacheDir: root.cacheDir; protocols: root.protocols
    onSavedChanged: disk.tidy()
  }

  Storage {
    id: disk
    cacheDir: root.cacheDir
    limit: root.config.cacheLimit; days: root.config.cacheDays
    onDropped: names => pictures.drop(names)
    onCleared: {
      root.savedLogos = {}
      oldLogosFetch.asked = {}
      pictures.forget()
      root.fetchLogos()
      root.refresh()
    }
  }

  // ---- When ----------------------------------------------------------------

  property bool ready: false
  property real scheduleDue: 0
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
    if (browsing) goFurther()
    if (!updating || !needed) return
    if (now >= scheduleDue) fetchSchedule()
    if (now >= standingsDue) fetchStandings()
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
    const saved = Cache.read(cacheFile.text(), Date.now())
    if (saved) {
      schedule = saved.games
      standings = saved.standings
      playoffs = saved.playoffs
    }
    ready = true
    pulse()
  }

  // ---- How -----------------------------------------------------------------

  component Ask: Fetch { protocols: root.protocols }

  // ---- Schedule ------------------------------------------------------------

  property var pages: []
  property string weekBefore: ""
  property string weekAfter: ""         // where it ends
  property int weeksBack: 0
  property int failures: 0

  function fetchSchedule() {
    if (weekFetch.running) return
    pages = []
    weeksBack = 0
    weekFetch.get(api + "schedule/now")
  }

  // Follows the weeks until there's enough ahead to list. A summer or a long
  // break is skipped by the league's own "next" date. Two weeks back come last,
  // for the latest results.
  Ask {
    id: weekFetch
    property string from: ""            // the day of the page
    onDone: output => {
      const week = Schedule.parseWeek(output)
      root.now = Date.now()
      if (!week) {
        // A minute, two, four, up to half an hour; early, to catch that beat.
        root.scheduleDue = root.now + Math.min(30, Math.pow(2, root.failures)) * root.minute - 5000
        root.failures = Math.min(root.failures + 1, 8)
        return
      }
      if (!root.pages.length) root.weekBefore = week.previous
      if (!root.weeksBack) root.weekAfter = week.next
      root.pages = root.pages.concat([week.games])
      let next = !root.weeksBack && root.pages.length < 3 ? week.next : ""
      if (!next && root.weeksBack < 2) next = root.weeksBack++ ? week.previous : root.weekBefore
      if (next) { from = next; get(root.api + "schedule/" + next); return }
      root.failures = 0
      root.settle(Schedule.join(root.pages))
      const ends = { since: from, horizon: root.weekAfter, weekEarlier: week.previous }
      const moved = JSON.stringify(ends) !== JSON.stringify(root.ends)
      root.ends = ends
      if (moved) root.forget()
      if (root.browsing) root.goFurther()
      root.scheduleDue = root.now + 30 * root.minute
      root.dropOldReadings()
      root.save()
    }
  }

  // The new schedule, and the games followed for themselves that it doesn't
  // reach. One that should have been in it has moved: the league knows where to.
  function settle(latest) {
    const missing = Object.keys(config.games).filter(id => config.games[id] && !latest.some(g => g.id === id))
    const ahead = missing.map(find).filter(game => game && weekAfter && game.day >= weekAfter)
    schedule = Schedule.join([latest, ahead])
    lostFetch.ids = missing.filter(id => !ahead.some(game => game.id === id))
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
    property var ids: []
    function next() { if (!running && ids.length) get(root.api + "gamecenter/" + ids.shift() + "/landing") }
    onDone: output => {
      const game = Schedule.parseGame(output)
      if (game) root.keep(game)
      next()
    }
  }

  // ---- The calendar --------------------------------------------------------

  // Weeks around the schedule, only as far as somebody looks, and for that
  // evening. They don't go into the cache.
  property var further: []
  property real furtherAt: 0
  // What's known: from this day, and until this one or, at "", for the season.
  property string since: ""
  property string horizon: ""
  property string weekEarlier: ""       // the one before that
  // What the schedule itself has of these.
  property var ends: ({ since: "", horizon: "", weekEarlier: "" })
  property var reaching: null           // { from, until }

  function forget() { further = []; Object.assign(root, ends) }
  function reach(from, until) {
    if (further.length && Date.now() - furtherAt > 6 * hour) forget()
    reaching = { from, until }
    goFurther()
  }
  function goFurther() {
    if (!reaching || furtherFetch.running) return
    const ahead = horizon && horizon <= reaching.until
    if (!ahead && !(weekEarlier && since > reaching.from)) return
    furtherFetch.week = ahead ? horizon : weekEarlier
    furtherFetch.get(api + "schedule/" + furtherFetch.week)
  }
  Ask {
    id: furtherFetch
    property string week: ""
    onDone: output => {
      const page = Schedule.parseWeek(output)
      if (!page) return                 // again on the next beat
      if (!root.further.length) root.furtherAt = Date.now()
      root.further = root.further.concat(page.games)
      if (week === root.horizon) root.horizon = page.next > week ? page.next : ""
      else if (week === root.weekEarlier) {
        root.since = week
        root.weekEarlier = page.previous < week ? page.previous : ""
      }
      if (root.browsing) root.goFurther()
    }
  }

  // ---- Standings and playoffs ----------------------------------------------

  property real standingsAt: 0

  function fetchStandings() {
    if (standingsFetch.running) return
    standingsDue = Date.now() + 10 * minute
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
      root.standingsDue = root.standingsAt + 6 * root.hour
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
        // Again in an hour, not six, or when somebody looks. Meanwhile a new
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
      ask.get(root.api + "gamecenter/" + game + "/play-by-play", ["-w", Reply.HEADERS])
    }
    PublishTimer { id: timer; beat: root.beat; onDue: if (root.updating) live.fetch() }
    Ask {
      id: ask
      property string game: ""
      onDone: output => {
        const reply = Reply.parse(output)
        const isNews = timer.heard(reply)
        // Another game was put up meanwhile.
        if (game !== live.game) timer.interval = 1
        const reading = isNews ? Game.parsePlayByPlay(reply.body) : null
        if (reading) root.receive([reading], "game", reply.age)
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
    scoresFetch.get(api + "score/" + days[scoresFetch.turn % days.length], ["-w", Reply.HEADERS])
  }

  Ask {
    id: scoresFetch
    property int turn: 0
    onDone: output => {
      const reply = Reply.parse(output)
      const scores = scoresTimer.heard(reply) ? Game.parseScores(reply.body) : null
      if (scores) root.receive(scores, "scores", reply.age)
    }
  }

  onBrowsingChanged: if (browsing) fetchScores()

  // ---- The delay -----------------------------------------------------------

  // Readings wait here until they're as old as the delay, and taken is when
  // that is. So the next one is known before the last one's time is up, and the
  // clock can head for it.
  readonly property int delay: config.delay * 1000
  property var waiting: []

  function receive(list, feed, age) {
    const at = Date.now()
    list.forEach(game => { game.feed = feed; game.taken = at - age * 1000 + delay })
    // Not with nothing to show meanwhile, or no play-by-play.
    const isMissing = ({ id }) => !(feed === "game" ? readings[id]?.feed === feed : readings[id] ?? others[id])
    const first = list.filter(game => !delay || isMissing(game)), rest = list.filter(game => !first.includes(game))
    waiting = waiting.concat(rest)
    if (first.length) put(first)
    if (rest.length) {
      readings = aimed(readings)
      others = aimed(others)
      updated()
    }
    release.set()
  }

  // Readings by id, with their clocks headed for the next ones.
  function aimed(shown) {
    const at = Date.now(), result = {}
    Object.keys(shown).forEach(id => {
      const next = waiting.find(game => game.id === id && game.feed === shown[id].feed)
      result[id] = next ? Game.headFor(shown[id], next, at) : shown[id]
    })
    return result
  }

  // On the screen, their clocks going on from the last ones.
  function put(list) {
    const at = Date.now(), fresh = {}
    list.forEach(game => {
      Game.goOnFrom(readings[game.id] ?? others[game.id], game, at)
      fresh[game.id] = game
    })
    const latest = Object.values(aimed(fresh))
    // Those with a play-by-play have the better feed.
    take(latest.filter(game => game.feed === "game" || !isRead(game)))
    if (browsing) others = Object.assign({}, others, aimed(fresh))
  }

  Timer {
    id: release
    function set() {
      if (!root.waiting.length) return
      interval = Math.max(1, Math.min(...root.waiting.map(game => game.taken)) - Date.now())
      restart()
    }
    onTriggered: {
      const at = Date.now(), due = root.waiting.filter(game => game.taken <= at)
      root.waiting = root.waiting.filter(game => game.taken > at)
      if (due.length) root.put(due)
      set()
    }
  }

  // Moved while a game is on: what's waiting moves along, and stays in order.
  property int lastDelay: delay
  onDelayChanged: {
    waiting.forEach(game => { game.taken += delay - lastDelay })
    lastDelay = delay
    release.set()
  }

  // New readings, each with the feed it's from.
  function take(list) {
    const latest = Object.assign({}, readings), heard = {}
    schedule.filter(({ id }) => calls[id]).forEach(({ id }) => { heard[id] = calls[id] })
    const starts = [], overtimes = [], ends = [], goals = [], feats = []
    list.filter(isWanted).forEach(game => {
      const previous = latest[game.id], { feed } = game
      if (Game.isStale(previous, game)) return
      latest[game.id] = game
      if (game.plays) heard[game.id] = game.plays
      if (!previous) return
      const sides = Game.goalsBetween(previous, game)
      if (sides.length) goals.push({ game, sides })
      // The scores don't say who.
      if (feed === "game" && previous.feed === feed) {
        Milestones.reached(books.milestones, books.milestonesAt, previous, game)
          .forEach(feat => feats.push({ game, feat }))
      }
      if (Game.isAhead(previous.state) && Game.isLive(game.state)) starts.push(game)
      if (Game.wentToOvertime(previous, game)) overtimes.push(game)
      if (!Game.isFinal(previous.state) && Game.isFinal(game.state)) ends.push(game)
    })
    now = Date.now()
    calls = heard
    readings = latest
    ends.forEach(game => finished(game))
    updated()
    starts.forEach(game => started(game))
    overtimes.forEach(game => overtime(game))
    goals.forEach(({ game, sides }) => goal(game, sides))
    feats.forEach(({ game, feat }) => milestone(game, feat))
    // The league needs a few minutes to post the result.
    if (ends.length) standingsDue = Math.min(standingsDue, now + 5 * minute)
  }

  function isWanted(game) { return game.id === guest || game.id === listening || Schedule.isFollowed(game, config) }

  function dropOldReadings() {
    const kept = {}
    schedule.filter(game => readings[game.id] && isWanted(game))
      .forEach(({ id }) => { kept[id] = readings[id] })
    readings = kept
  }

  // ---- The open game -------------------------------------------------------

  // Kept when it closes, to have something at once the next time.
  onWatchingChanged: {
    if (!watching) return
    if (details?.id !== watching) details = videos = null
    Qt.callLater(fetchDetails)
  }

  Timer {
    // The stars and highlights take a while anyway.
    interval: (root.activeGames.concat(root.current ?? []).some(g => g.id === root.watching) ? 1 : 5) * root.minute
    repeat: true
    running: root.watching !== ""
    onTriggered: root.fetchDetails()
  }
  Timer {
    // Somebody is waiting for what didn't come.
    interval: root.beat; repeat: true
    running: root.watching !== "" && !(root.details && root.videos)
    onTriggered: if (root.details) root.fetchVideos(); else root.fetchDetails()
  }

  function fetchDetails() {
    if (!watching || landingFetch.running || railFetch.running) return
    landingFetch.get(api + "gamecenter/" + watching + "/landing")
  }

  // The league has it in two halves.
  Ask {
    id: landingFetch
    onDone: output => {
      railFetch.landing = output
      if (root.watching) railFetch.get(root.api + "gamecenter/" + root.watching + "/right-rail")
    }
  }
  Ask {
    id: railFetch
    property string landing: ""
    onDone: output => {
      const latest = Details.parse(landing, output)
      if (latest && latest.id === root.watching) { root.details = latest; root.fetchVideos() }
      // Another game was opened meanwhile.
      else if (latest) root.fetchDetails()
    }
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
      else root.videos = found
    }
  }

  // ---- Logos and cache -----------------------------------------------------

  readonly property var logoNames: Teams.TEAMS.map(({ abbrev }) => Throwbacks.kit(abbrev, eraOf(abbrev)).file)

  onSavedLogosChanged: disk.tidy()

  readonly property string logosScript: Paths.of(Qt.resolvedUrl("logos.sh"))
  function fetchLogos() {
    if (logosFetch.running) return
    logosDue = Date.now() + 10 * minute
    logosFetch.run(["sh", logosScript, cacheDir, logoBase, protocols].concat(logoNames))
  }

  function readLogos(output) {
    const saved = {}
    output.split("\n").filter(Boolean).forEach(name => { saved[name] = true })
    savedLogos = saved
    return saved
  }

  Ask {
    id: logosFetch
    onDone: output => {
      const saved = root.readLogos(output)
      if (root.logoNames.every(name => saved[name])) root.logosDue = Date.now() + 24 * root.hour
    }
  }

  // Those of other years, when somebody looks: "nhl/HFD_19791980-19911992", or
  // from a league that's no more.
  function wantLogos(logos) {
    const names = logos.filter(logo => logo && !oldLogosFetch.asked[logo] && !savedLogos[logo.replace(/^.*\//, "")])
    names.forEach(logo => { oldLogosFetch.asked[logo] = true })
    oldLogosFetch.waiting = oldLogosFetch.waiting.concat(names)
    oldLogosFetch.next()
  }
  Ask {
    id: oldLogosFetch
    property var asked: ({})
    property var waiting: []
    property var asking: []
    function next() {
      if (running || !waiting.length) return
      const league = waiting[0].split("/")[0] + "/", isIts = logo => logo.startsWith(league)
      asking = waiting.filter(isIts)
      waiting = waiting.filter(logo => !isIts(logo))
      const names = asking.map(logo => logo.replace(league, ""))
      run(["sh", root.logosScript, root.cacheDir, root.logoBase.replace("nhl/", league), root.protocols].concat(names))
    }
    onDone: output => {
      const saved = root.readLogos(output)
      // What didn't come can be asked for again, the next time somebody looks.
      asking.filter(logo => !saved[logo.replace(/^.*\//, "")]).forEach(logo => { delete asked[logo] })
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
