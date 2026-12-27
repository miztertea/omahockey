.pragma library
.import "Clean.js" as Clean
.import "Game.js" as Game

// The league's schedule, and which of its games matter to someone who follows
// teams, an array of abbreviations with the most important first. A game here:
//   { id, day, start, state, tbd, away, home, awayScore, homeScore, extra, arena, tv }
// with the teams as abbreviations. extra is "OT" or "SO" if it took that, and tv
// the channels, see Clean.js.

const MINUTE = 60000
const HOUR = 60 * MINUTE
const MAX_GAMES = 400

// ---- Parsing ---------------------------------------------------------------

// schedule/<day>: a week of the whole league, and the days the pages around it start.
function parseWeek(text) {
  const data = Clean.parseJson(text)
  if (!data || !Array.isArray(data.gameWeek)) return null
  const games = []
  Clean.list(data.gameWeek, 14).filter(Boolean).forEach(({ date, games: raw }) => {
    Clean.list(raw, 40).filter(Boolean).forEach(g => {
      const away = g.awayTeam || {}, home = g.homeTeam || {}
      games.push(clean({
        id: g.id, day: date, start: Clean.time(g.startTimeUTC),
        state: Game.stateOf(g), tbd: g.gameScheduleState === "TBD",
        away: away.abbrev, home: home.abbrev, awayScore: away.score, homeScore: home.score,
        extra: g.gameOutcome?.lastPeriodType, arena: g.venue?.default, tv: g.tvBroadcasts
      }))
    })
  })
  return {
    games: games.filter(Boolean), next: Clean.day(data.nextStartDate), previous: Clean.day(data.previousStartDate)
  }
}

function clean(raw) {
  if (!raw || typeof raw !== "object") return null
  const game = {
    id: Clean.id(raw.id), day: Clean.day(raw.day), start: Clean.integer(raw.start, 1e14),
    state: Clean.gameState(raw.state), tbd: raw.tbd === true,
    away: Clean.abbrev(raw.away), home: Clean.abbrev(raw.home),
    awayScore: Clean.integer(raw.awayScore, 99), homeScore: Clean.integer(raw.homeScore, 99),
    extra: Clean.matching(raw.extra, /^(OT|SO)$/),
    arena: Clean.text(raw.arena, 40), tv: Clean.channels(raw.tv)
  }
  return game.id && game.day && game.start && game.away && game.home ? game : null
}

// Pages of games as one list, in the order they're played; a later page wins
// a repeat.
function join(pages) {
  const byId = {}
  pages.forEach(page => page.forEach(game => { byId[game.id] = game }))
  return Object.values(byId)
    .sort((a, b) => a.start - b.start || (a.id < b.id ? -1 : 1))
    .slice(0, MAX_GAMES)
}

// The schedule with the latest readings laid over it. A game that's called off
// stays off, and one that's over stays over.
function withReadings(games, readings) {
  return games.map(game => {
    const r = readings[game.id]
    if (!r || !r.state || Game.isCalledOff(game.state)) return game
    if (Game.isFinal(game.state) && !Game.isFinal(r.state)) return game
    return Object.assign({}, game, {
      state: r.state, awayScore: r.away.score, homeScore: r.home.score,
      extra: Game.isFinal(r.state) && r.periodType !== "REG" ? r.periodType : game.extra
    })
  })
}

// ---- Which games -----------------------------------------------------------

// The better of the two teams' places in the list, or its length for neither.
function rank(game, teams) {
  return Math.min(...[game.away, game.home].map(t => teams.includes(t) ? teams.indexOf(t) : teams.length))
}

function followed(games, teams) { return games.filter(game => rank(game, teams) < teams.length) }

// On now, about to start, or past its start and not marked live yet. In the
// order to show them.
function active(games, teams, now) {
  const live = game => Game.isLive(game.state) ? 1 : 0
  return followed(games, teams).filter(game => {
    if (live(game)) return now - game.start < 24 * HOUR
    return Game.isAhead(game.state) && !game.tbd
      && game.start - now < 15 * MINUTE && now - game.start < 6 * HOUR
  }).sort((a, b) => live(b) - live(a) || rank(a, teams) - rank(b, teams) || a.start - b.start)
}

function upcoming(games, teams, now) {
  return followed(games, teams).filter(game => Game.isAhead(game.state) && game.start > now)
    .sort((a, b) => a.start - b.start || rank(a, teams) - rank(b, teams))
}

function startingSoon(games, teams, now, minutes) {
  return upcoming(games, teams, now).filter(game => !game.tbd && game.start - now <= minutes * MINUTE)
}

// The latest score is still worth a look, though it's no longer up.
function isRecent(game, now) { return Game.isFinal(game.state) && now - game.start < 8 * HOUR }

// All that are over, newest first, and those of the last hours.
function results(games, teams) { return followed(games, teams).filter(game => Game.isFinal(game.state)).reverse() }
function finals(games, teams, now) {
  return results(games, teams).filter(game => now >= game.start && now - game.start < 12 * HOUR)
}

// Everybody else's games on the league's current day, which goes on past
// midnight until the last of them is over: on now, then later, then finished.
function around(games, teams, now) {
  const day = games.find(game => now - game.start < 8 * HOUR)?.day
  const turn = game => Game.isLive(game.state) ? 0 : Game.isFinal(game.state) ? 2 : 1
  return games
    .filter(game => game.day === day && !Game.isCalledOff(game.state) && rank(game, teams) === teams.length)
    .sort((a, b) => turn(a) - turn(b) || a.start - b.start)
}

// Has begun, or should have, and isn't over.
function isOn(game, now) { return game.start <= now && !Game.isFinal(game.state) && !Game.isCalledOff(game.state) }

// The lists of games show tonight's: on now, then later, then finished. A line
// is shaped like a reading, whether or not there's been one, with seconds at
// -1 for a clock not heard from.
function board(games, teams, readings, now) {
  const on = active(games, teams, now)
  const later = upcoming(games, teams, now).filter(game => game.start - now < 12 * HOUR && !on.includes(game))
  return on.concat(later, finals(games, teams, now)).map(game => line(game, readings[game.id]))
}

function line(game, reading) {
  const r = reading || { period: 0, periodType: game.extra || "REG", maxRegulation: 3, seconds: -1 }
  return {
    id: game.id, state: game.state, start: game.start, tbd: game.tbd, arena: game.arena, tv: game.tv,
    away: { abbrev: game.away, score: game.awayScore }, home: { abbrev: game.home, score: game.homeScore },
    period: r.period, periodType: r.periodType, maxRegulation: r.maxRegulation, seconds: r.seconds,
    running: !!r.running && !r.intermission, intermission: !!r.intermission, taken: r.taken || 0
  }
}

// Seconds left on a line's clock, counted on from when it was read.
function secondsLeft(line, now) {
  return Math.max(0, line.seconds - (line.running ? Math.max(0, now - line.taken) / 1000 : 0))
}
