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
    autoRefresh: s.autoRefresh !== false
  }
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
        away: away.abbrev, home: home.abbrev, awayScore: away.score, homeScore: home.score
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
    awayScore: Model.cleanInt(g.awayScore, 99), homeScore: Model.cleanInt(g.homeScore, 99)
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
  return tracked(Model.upcoming(games, now, games.length), teams).slice(0, count)
}

// Finished in the last hours, newest first.
function finals(games, teams, now) {
  return tracked(games, teams).filter(function(g) {
    return Model.isFinal(g.state) && now >= g.start && now - g.start < 12 * 3600000
  }).reverse()
}

// ---- Cache ---------------------------------------------------------------

function writeCache(games, records, now) {
  return JSON.stringify({ version: 1, saved: now, games: games, records: records })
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
  return { games: joinWeeks([games]), records: records }
}
