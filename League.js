.pragma library
.import "Model.js" as Model

// Pure logic for following several teams: settings, the league schedule, the
// scores feed, which game to show, and the cache. Like Model.js, it checks
// everything it is given, the cache file included.

var DAY = 86400000
var MAX_GAMES = 400

// [abbreviation, name, division]
var TEAMS = [
  ["BOS", "Boston Bruins", "Atlantic"], ["BUF", "Buffalo Sabres", "Atlantic"],
  ["DET", "Detroit Red Wings", "Atlantic"], ["FLA", "Florida Panthers", "Atlantic"],
  ["MTL", "Montréal Canadiens", "Atlantic"], ["OTT", "Ottawa Senators", "Atlantic"],
  ["TBL", "Tampa Bay Lightning", "Atlantic"], ["TOR", "Toronto Maple Leafs", "Atlantic"],
  ["CAR", "Carolina Hurricanes", "Metropolitan"], ["CBJ", "Columbus Blue Jackets", "Metropolitan"],
  ["NJD", "New Jersey Devils", "Metropolitan"], ["NYI", "New York Islanders", "Metropolitan"],
  ["NYR", "New York Rangers", "Metropolitan"], ["PHI", "Philadelphia Flyers", "Metropolitan"],
  ["PIT", "Pittsburgh Penguins", "Metropolitan"], ["WSH", "Washington Capitals", "Metropolitan"],
  ["CHI", "Chicago Blackhawks", "Central"], ["COL", "Colorado Avalanche", "Central"],
  ["DAL", "Dallas Stars", "Central"], ["MIN", "Minnesota Wild", "Central"],
  ["NSH", "Nashville Predators", "Central"], ["STL", "St. Louis Blues", "Central"],
  ["UTA", "Utah Mammoth", "Central"], ["WPG", "Winnipeg Jets", "Central"],
  ["ANA", "Anaheim Ducks", "Pacific"], ["CGY", "Calgary Flames", "Pacific"],
  ["EDM", "Edmonton Oilers", "Pacific"], ["LAK", "Los Angeles Kings", "Pacific"],
  ["SEA", "Seattle Kraken", "Pacific"], ["SJS", "San Jose Sharks", "Pacific"],
  ["VAN", "Vancouver Canucks", "Pacific"], ["VGK", "Vegas Golden Knights", "Pacific"]
].map(function(t) { return { abbrev: t[0], name: t[1], division: t[2] } })

function team(abbrev) {
  for (var i = 0; i < TEAMS.length; i++) if (TEAMS[i].abbrev === abbrev) return TEAMS[i]
  return null
}

// What a team's called in lights: the nickname, "Red Wings", "Canes".
function nickname(abbrev) {
  var t = team(abbrev)
  if (!t) return abbrev
  if (abbrev === "CAR") return "Canes"
  var two = /(Red Wings|Maple Leafs|Blue Jackets|Golden Knights)$/.exec(t.name)
  return two ? two[1] : t.name.split(" ").pop()
}

// Qt puts a narrow no-break space before AM and PM. Fonts that lack it borrow
// one, and the whole line shifts.
function plainSpaces(s) { return String(s).replace(/[\u202f\u2009\u00a0]/g, " ") }

function scoreLine(m) {
  return m.away.abbrev + " " + m.away.score + "–" + m.home.score + " " + m.home.abbrev
}

function periodName(g, strings) {
  var key = Model.periodKey(g)
  return key === "period.otN" ? strings.t(key).arg(g.period - g.maxRegulation) : strings.t(key)
}

// ---- Settings ------------------------------------------------------------

// A list, or "CAR, BOS" as typed after `omarchy bar set`: known teams only,
// each once, in the order given.
function cleanTeams(v) {
  var list = Array.isArray(v) ? v : typeof v === "string" ? v.split(/[\s,]+/) : []
  var out = []
  for (var i = 0; i < list.length && i < 100; i++) {
    var a = Model.cleanAbbrev(list[i])
    if (team(a) && out.indexOf(a) < 0) out.push(a)
  }
  return out
}

// The scorebug designs, in the order they're offered: the setting, and the
// file in bugs/.
var STYLES = {
  barnburner: "BarnBurner", topshelf: "TopShelf", faceoff: "FaceOff",
  freshsheet: "FreshSheet", fivehole: "FiveHole", bardown: "BarDown"
}

var SIZES = { small: 0.85, medium: 1, large: 1.25, custom: 1 }

function cleanScale(v) {
  var n = Number(v)
  if (v === null || v === "" || !isFinite(n) || n <= 0) return 1
  return Math.round(Math.max(0.5, Math.min(3, n)) * 100) / 100
}

function cleanX(v) {
  var n = Number(v)
  return v === null || !isFinite(n) ? 0 : Math.round(Math.max(-1, Math.min(1, n)) * 1000) / 1000
}

function sizeFactor(config) { return config.size === "custom" ? config.scale : SIZES[config.size] }

// teams: everyone tracked, highest priority first. favorites: the ones that
// may pop up over your screen; until chosen, just the top team.
function readSettings(raw) {
  var s = raw && typeof raw === "object" ? raw : {}
  var teams = cleanTeams(s.teams)
  var chosen = s.favorites !== undefined && s.favorites !== null
  return {
    teams: teams,
    favorites: chosen ? cleanTeams(s.favorites).filter(function(a) { return teams.indexOf(a) >= 0 })
      : teams.slice(0, 1),
    autoRefresh: s.autoRefresh !== false,
    showAtPuckDrop: s.showAtPuckDrop !== false,
    showGoals: s.showGoals !== false,
    celebrateWins: s.celebrateWins !== false,
    style: STYLES.hasOwnProperty(String(s.style)) ? String(s.style) : "barnburner",
    // Desktop notifications, for favorites: all of them, then each kind.
    notifications: s.notifications === true,
    notifySoon: s.notifySoon !== false,
    notifyStart: s.notifyStart !== false,
    notifyGoals: s.notifyGoals !== false,
    notifyAgainst: s.notifyAgainst === true,
    notifyFinal: s.notifyFinal !== false,
    // The words beside the puck in the bar: always, only while a game is on,
    // or never.
    barText: /^(live|never)$/.test(String(s.barText || "")) ? String(s.barText) : "always",
    size: SIZES[s.size] ? String(s.size) : "medium",
    // How big "custom" is, next to medium.
    scale: cleanScale(s.scale),
    // Where it sits: along the top or the bottom, and how far from the middle
    // toward either side, -1 to 1, so it's the same place on any screen.
    edge: s.edge === "bottom" ? "bottom" : "top",
    x: cleanX(s.x),
    // A screen's name, or "" for whichever has the focus.
    monitor: /^[A-Za-z0-9._-]{1,40}$/.test(String(s.monitor || "")) ? String(s.monitor) : ""
  }
}

// Changes to the lists, as the settings to save.
function toggleTeam(config, abbrev) {
  var teams = config.teams.slice(), favorites = config.favorites.slice()
  var i = teams.indexOf(abbrev)
  if (i >= 0) {
    teams.splice(i, 1)
    favorites = favorites.filter(function(a) { return a !== abbrev })
  } else if (team(abbrev)) {
    if (!teams.length) favorites = [abbrev]
    teams.push(abbrev)
  }
  return { teams: teams, favorites: favorites }
}

function toggleFavorite(config, abbrev) {
  var on = config.favorites.indexOf(abbrev) >= 0
  return {
    teams: config.teams.slice(),
    favorites: config.teams.filter(function(a) {
      return a === abbrev ? !on : config.favorites.indexOf(a) >= 0
    })
  }
}

function moveUp(config, abbrev) {
  var teams = config.teams.slice(), i = teams.indexOf(abbrev)
  if (i > 0) { teams.splice(i, 1); teams.splice(i - 1, 0, abbrev) }
  return { teams: teams, favorites: config.favorites.slice() }
}

// ---- Schedule ------------------------------------------------------------

function cleanDay(v) {
  var s = String(v || "")
  return /^\d{4}-\d{2}-\d{2}$/.test(s) ? s : ""
}

// A postponed game keeps gameState "FUT": the schedule state says it's off.
function stateOf(g) {
  var off = String(g.gameScheduleState || "")
  return /^(PPD|SUSP|CNCL)$/.test(off) ? off : Model.cleanState(g.gameState)
}

// schedule/<day> -> { games, next }: a week of the whole league, and the day
// the following page starts on.
function parseWeek(text) {
  var data = Model.parseJson(text)
  if (!data || !Array.isArray(data.gameWeek)) return null
  var games = []
  data.gameWeek.slice(0, 14).forEach(function(d) {
    var day = cleanDay(d && d.date)
    var list = d && Array.isArray(d.games) ? d.games.slice(0, 40) : []
    list.forEach(function(g) {
      g = g || {}
      var away = g.awayTeam || {}, home = g.homeTeam || {}
      var c = cleanGame({
        id: g.id, day: day, start: Model.cleanTime(g.startTimeUTC), state: stateOf(g),
        tbd: g.gameScheduleState === "TBD",
        away: away.abbrev, home: home.abbrev, awayScore: away.score, homeScore: home.score,
        extra: g.gameOutcome && g.gameOutcome.lastPeriodType
      })
      if (c) games.push(c)
    })
  })
  return { games: games, next: cleanDay(data.nextStartDate) }
}

function cleanGame(g) {
  if (!g || typeof g !== "object") return null
  var out = {
    id: Model.cleanId(g.id), day: cleanDay(g.day),
    start: typeof g.start === "number" && isFinite(g.start) && g.start > 0 ? g.start : 0,
    state: Model.cleanState(g.state), tbd: g.tbd === true,
    away: Model.cleanAbbrev(g.away), home: Model.cleanAbbrev(g.home),
    awayScore: Model.cleanInt(g.awayScore, 99), homeScore: Model.cleanInt(g.homeScore, 99),
    // How a finished game was settled past regulation.
    extra: /^(OT|SO)$/.test(String(g.extra || "")) ? String(g.extra) : ""
  }
  return out.id && out.day && out.start && out.away && out.home ? out : null
}

// Pages of games -> one list in start order; a later page wins a repeat.
function joinWeeks(pages) {
  var byId = {}
  pages.forEach(function(p) { p.forEach(function(g) { byId[g.id] = g }) })
  return Object.keys(byId).map(function(id) { return byId[id] })
    .sort(function(a, b) { return a.start - b.start || (a.id < b.id ? -1 : 1) })
    .slice(0, MAX_GAMES)
}

// ---- Scores --------------------------------------------------------------

// score/<day> -> every game that day, in the shape Model.parseLanding gives,
// without the on-ice situation and events.
function parseScores(text) {
  var data = Model.parseJson(text)
  if (!data || !Array.isArray(data.games)) return null
  var out = []
  data.games.slice(0, 40).forEach(function(g) {
    var s = g ? Model.parseLanding(JSON.stringify({
      id: g.id, gameState: stateOf(g), startTimeUTC: g.startTimeUTC,
      awayTeam: g.awayTeam, homeTeam: g.homeTeam,
      periodDescriptor: g.periodDescriptor, clock: g.clock
    })) : null
    if (s) out.push(s)
  })
  return out
}

// A reply with a last line of "age|cache-control|etag" from curl. The league
// publishes a new copy of its feeds every so often, 20 seconds when this was
// written, and says how old this one is. left: seconds until the next, or -1
// if it doesn't say. tag: which copy it is.
function splitReply(text) {
  var s = String(text || ""), i = s.lastIndexOf("\n")
  var h = s.slice(i + 1).split("|")
  if (i < 0 || h.length !== 3) return { body: s, age: 0, left: -1, tag: "" }
  var age = Model.cleanInt(h[0], 60)
  var most = /s-maxage=(\d{1,6})/.exec(h[1]) || /max-age=(\d{1,6})/.exec(h[1])
  return {
    body: s.slice(0, i), age: age, tag: h[2].slice(0, 200),
    left: most ? Math.max(0, Math.min(60, Number(most[1]) - age)) : -1
  }
}

// Seconds of hockey played, to tell which of two readings is newer.
function progress(s) {
  if (Model.isFinal(s.state)) return Infinity
  if (!Model.isLive(s.state)) return -1
  // Intermission counts down its own clock: the period is over.
  return s.period * 1200 + (s.intermission ? 1200 : 1200 - Math.min(1200, s.seconds))
}

// The scores and play-by-play feeds are cached apart, so switching between
// them can step back in time and replay a goal. Within one feed a step back
// is real: a clock put back after a review.
function isStale(prev, next, sameFeed) {
  return !!prev && !sameFeed && progress(next) < progress(prev)
}

// Sides that scored between two readings. Not the point a shootout win adds.
function goalsBetween(prev, next) {
  if (!prev || prev.id !== next.id || next.periodType === "SO") return []
  return ["away", "home"].filter(function(side) { return next[side].score > prev[side].score })
}

// The schedule with the latest readings laid over it. A game that's called
// off stays off.
function withReadings(games, readings) {
  return games.map(function(g) {
    var r = readings[g.id]
    if (!r || !r.state || /^(PPD|SUSP|CNCL)$/.test(g.state)) return g
    if (Model.isFinal(g.state) && !Model.isFinal(r.state)) return g
    var c = JSON.parse(JSON.stringify(g))
    c.state = r.state
    c.awayScore = r.away.score
    c.homeScore = r.home.score
    return c
  })
}

// ---- Which games ---------------------------------------------------------

// The best place either side has in the list; past the end if neither does.
function rank(g, teams) {
  var a = teams.indexOf(g.away), h = teams.indexOf(g.home)
  return Math.min(a < 0 ? teams.length : a, h < 0 ? teams.length : h)
}

function tracked(games, teams) {
  return games.filter(function(g) { return rank(g, teams) < teams.length })
}

// The side to cheer for: the higher ranked team when both are tracked.
function ourSide(g, teams) {
  var r = rank(g, teams)
  return r >= teams.length ? "" : g.home === teams[r] ? "home" : "away"
}

// Live, about to start, or past its start but not marked live yet. In the
// order to show them: live first, then by rank.
function active(games, teams, now) {
  return tracked(games, teams).filter(function(g) {
    if (Model.isLive(g.state)) return now - g.start < DAY
    return (g.state === "PRE" || g.state === "FUT") && !g.tbd
      && g.start - now < 15 * 60000 && now - g.start < 6 * 3600000
  }).sort(function(a, b) {
    return (Model.isLive(b.state) ? 1 : 0) - (Model.isLive(a.state) ? 1 : 0)
      || rank(a, teams) - rank(b, teams) || a.start - b.start
  })
}

// The game on the scorebug: the one picked by hand while it's on, else the
// top one.
function pick(activeGames, pinned) {
  for (var i = 0; i < activeGames.length; i++) if (activeGames[i].id === pinned) return activeGames[i]
  return activeGames[0] || null
}

function upcoming(games, teams, now, count) {
  return tracked(Model.upcoming(games, now, games.length), teams)
    .sort(function(a, b) { return a.start - b.start || rank(a, teams) - rank(b, teams) }).slice(0, count)
}

// Starting in the next quarter of an hour.
function soon(games, teams, now) {
  return tracked(games, teams).filter(function(g) {
    return (g.state === "FUT" || g.state === "PRE") && !g.tbd && g.start > now && g.start - now <= 15 * 60000
  })
}

// Who scored a side's latest goal, or "" while the list of goals hasn't
// caught up with the score.
function lastScorer(r, side) {
  var goals = (r.events || []).filter(function(e) { return e.kind === "goal" && e.team === r[side].abbrev })
  return goals.length && goals.length === r[side].score ? goals[goals.length - 1].who : ""
}

// Notifications draw a little markup in their text. None of ours is meant.
function noMarkup(s) { return String(s).replace(/[<>&]/g, "") }

// Finished in the last hours, newest first.
function finals(games, teams, now) {
  return tracked(games, teams).filter(function(g) {
    return Model.isFinal(g.state) && now >= g.start && now - g.start < 12 * 3600000
  }).reverse()
}

// One line of the games list: the schedule's game and its latest reading, if
// there is one.
function mini(g, r) {
  return {
    id: g.id, state: g.state, start: g.start, tbd: g.tbd,
    away: { abbrev: g.away, score: g.awayScore }, home: { abbrev: g.home, score: g.homeScore },
    period: r ? r.period : 0, periodType: r ? r.periodType : g.extra || "REG",
    maxRegulation: r ? r.maxRegulation : 3,
    seconds: r ? r.seconds : -1, running: !!r && r.running && !r.intermission,
    intermission: !!r && r.intermission, taken: r ? r.taken || 0 : 0
  }
}

// Tonight for the tracked teams: on now, then later, then finished.
function board(games, teams, readings, now) {
  var on = active(games, teams, now)
  var later = upcoming(games, teams, now, 40).filter(function(g) {
    return g.start - now < 12 * 3600000 && on.indexOf(g) < 0
  })
  return on.concat(later, finals(games, teams, now)).map(function(g) { return mini(g, readings[g.id]) })
}

// Seconds left, counted on from when the reading was taken.
function clockNow(m, now) {
  return Math.max(0, m.running ? m.seconds - Math.max(0, now - m.taken) / 1000 : m.seconds)
}

// ---- Cache ---------------------------------------------------------------

function writeCache(games, records, now, playoffs) {
  return JSON.stringify({ version: 1, saved: now, games: games, records: records, playoffs: playoffs || null })
}

// What was known last time, or null. A game that was live then has moved on:
// it goes back to "should be on", which gets it fetched before it's shown.
function readCache(text, now) {
  var d = Model.parseJson(text)
  if (!d || d.version !== 1 || typeof d.saved !== "number") return null
  if (!(d.saved <= now + DAY && now - d.saved < 30 * DAY) || !Array.isArray(d.games)) return null
  var games = []
  d.games.slice(0, MAX_GAMES).forEach(function(raw) {
    var g = cleanGame(raw)
    if (!g) return
    if (Model.isLive(g.state)) { g.state = "FUT"; g.awayScore = 0; g.homeScore = 0 }
    games.push(g)
  })
  var records = {}
  TEAMS.forEach(function(t) {
    var r = d.records && d.records[t.abbrev]
    if (/^\d{1,2}-\d{1,2}-\d{1,2}$/.test(String(r || ""))) records[t.abbrev] = String(r)
  })
  // Playoffs.js checks its own part.
  return { games: joinWeeks([games]), records: records, playoffs: d.playoffs || null }
}
