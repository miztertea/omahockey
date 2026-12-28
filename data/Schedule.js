.pragma library
.import "Clean.js" as Clean
.import "Game.js" as Game

// The league's schedule, and which of its games matter to someone. follow is the
// settings: { teams, favorites, games }, with the followed teams, the most
// important first, those with their bell on, and the games with a bell of their
// own, on or off, by id. A game here:
//   { id, day, start, state, tbd, away, home, awayScore, homeScore, extra, arena, tv }
// with the teams as abbreviations. extra is "OT" or "SO" if it took that, and tv
// the channels, see Clean.js.

const MINUTE = 60000
const HOUR = 60 * MINUTE
const MAX_GAMES = 400
const USUAL_LENGTH = 160 * MINUTE

// Those that were still to be played, or being played, and now aren't. What came of
// the ones from before today is no news.
function newlyOff(before, after, now) {
  const were = before.filter(({ state }) => Game.isAhead(state) || Game.isLive(state)).map(({ id }) => id)
  return after.filter(({ id, state, start }) => Game.isCalledOff(state) && were.includes(id) && start > now - 12 * HOUR)
}

// ---- Parsing ---------------------------------------------------------------

// schedule/<day>: a week of the whole league, and the day the next page starts.
function parseWeek(text) {
  const data = Clean.parseJson(text)
  if (!data || !Array.isArray(data.gameWeek)) return null
  const games = []
  Clean.list(data.gameWeek, 14).filter(Boolean).forEach(({ date, games: raw }) => {
    Clean.list(raw, 40).filter(Boolean).forEach(g => {
      games.push(fromLeague(g, date))
    })
  })
  return {
    games: games.filter(Boolean), from: Clean.day(data.gameWeek[0]?.date), next: Clean.day(data.nextStartDate)
  }
}

// gamecenter/<id>/landing: one game, wherever in the season it is.
function parseGame(text) {
  const data = Clean.parseJson(text)
  return data && fromLeague(data, data.gameDate)
}

function fromLeague(raw, day) {
  const away = raw.awayTeam || {}, home = raw.homeTeam || {}
  return clean({
    id: raw.id, day, start: Clean.time(raw.startTimeUTC),
    state: Game.stateOf(raw), tbd: raw.gameScheduleState === "TBD",
    away: away.abbrev, home: home.abbrev, awayScore: away.score, homeScore: home.score,
    extra: raw.gameOutcome?.lastPeriodType, arena: raw.venue?.default, tv: raw.tvBroadcasts
  })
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
function join(pages, max = MAX_GAMES) {
  const byId = {}
  pages.forEach(page => page.forEach(game => { byId[game.id] = game }))
  return Object.values(byId)
    .sort((a, b) => a.start - b.start || (a.id < b.id ? -1 : 1))
    .slice(0, max)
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

// From a schedule's game, or a reading.
function teamsOf({ away, home }) { return [away.abbrev ?? away, home.abbrev ?? home] }
function isOurs(game, { teams }) { return teamsOf(game).some(team => teams.includes(team)) }

// Whether it comes up by itself: as its teams have it, unless it has its own way.
function teamBell(game, { favorites }) { return teamsOf(game).some(team => favorites.includes(team)) }
function hasBell(game, follow) { return follow.games[game.id] ?? teamBell(game, follow) }

// The games with a bell of their own, once this one's is switched.
function switchBell(game, follow) {
  const games = Object.assign({}, follow.games), on = !hasBell(game, follow)
  delete games[game.id]
  if (on !== teamBell(game, follow)) games[game.id] = on
  return games
}

// How important it is, 0 for the most: the better of the two teams' places in
// the list, then a game followed for itself, then those of a team with the bell
// switched off, and Infinity for anybody else's.
function rank(game, follow) {
  const { teams } = follow, bell = follow.games[game.id]
  if (!isOurs(game, follow)) return bell ? teams.length : Infinity
  if (bell === false) return teams.length + 1
  return Math.min(...teamsOf(game).filter(team => teams.includes(team)).map(team => teams.indexOf(team)))
}
function isFollowed(game, follow) { return rank(game, follow) < Infinity }
function followed(games, follow) { return games.filter(game => isFollowed(game, follow)) }

// On now, about to start, or past its start and not marked live yet. In the
// order to show them.
function active(games, follow, now) {
  const live = game => Game.isLive(game.state) ? 1 : 0
  return followed(games, follow).filter(game => {
    if (live(game)) return now - game.start < 24 * HOUR
    return Game.isAhead(game.state) && !game.tbd
      && game.start - now < 15 * MINUTE && now - game.start < 6 * HOUR
  }).sort((a, b) => live(b) - live(a) || rank(a, follow) - rank(b, follow) || a.start - b.start)
}

function upcoming(games, follow, now) {
  return followed(games, follow).filter(game => Game.isAhead(game.state) && game.start > now)
    .sort((a, b) => a.start - b.start || rank(a, follow) - rank(b, follow))
}

function startingSoon(games, follow, now, minutes) {
  return upcoming(games, follow, now)
    .filter(game => hasBell(game, follow) && !game.tbd && game.start - now <= minutes * MINUTE)
}

// In the first minutes after it ended. The league doesn't say when that was:
// horn is when we heard it, and without one it took as long as they usually do.
function isJustOver(game, horn, minutes, now) {
  const ended = Math.min(now, horn ?? game.start + USUAL_LENGTH)
  return Game.isFinal(game.state) && now - ended < minutes * MINUTE
}

// Your teams' that are over, newest first, and all you followed of the last hours.
function results(games, follow) {
  return games.filter(game => Game.isFinal(game.state) && isOurs(game, follow)).reverse()
}
function finals(games, follow, now) {
  return followed(games, follow).filter(game => Game.isFinal(game.state) && now >= game.start && !isPast(game, now))
    .reverse()
}
// Over for so long that its own bell can go.
function isPast(game, now) { return Game.isFinal(game.state) && now - game.start >= 12 * HOUR }

// Everybody else's games on the league's current day, which goes on past
// midnight until the last of them is over: on now, then later, then finished.
// One you followed for itself is back among them once it's over.
function around(games, follow, now) {
  const day = games.find(game => now - game.start < 8 * HOUR)?.day
  const turn = game => Game.isLive(game.state) ? 0 : Game.isFinal(game.state) ? 2 : 1
  return games
    .filter(game => game.day === day && !Game.isCalledOff(game.state) && !isOurs(game, follow)
      && (Game.isFinal(game.state) || !isFollowed(game, follow)))
    .sort((a, b) => turn(a) - turn(b) || a.start - b.start)
}

// Has begun, or should have, and isn't over.
function isOn(game, now) { return game.start <= now && !Game.isFinal(game.state) && !Game.isCalledOff(game.state) }

// What's on the radio, or about to be: the pregame starts half an hour before.
// Those you follow come first.
function isOnAir(game, now) {
  return Game.isLive(game.state) || Game.isAhead(game.state) && !game.tbd
    && game.start - now <= 30 * MINUTE && now - game.start < 6 * HOUR
}
function onAir(games, follow, now) {
  const place = game => Math.min(rank(game, follow), 1000)
  return games.filter(game => isOnAir(game, now)).sort((a, b) => place(a) - place(b) || a.start - b.start)
}

// The lists of games show tonight's: on now, then later, then finished. A line
// is shaped like a reading, whether or not there's been one, with seconds at
// -1 for a clock not heard from.
function board(games, follow, readings, now) {
  const on = active(games, follow, now)
  const later = upcoming(games, follow, now).filter(game => game.start - now < 12 * HOUR && !on.includes(game))
  return on.concat(later, finals(games, follow, now)).map(game => line(game, readings[game.id]))
}

function line(game, reading) {
  const r = reading || { period: 0, periodType: game.extra || "REG", maxRegulation: 3, seconds: -1 }
  return {
    id: game.id, state: game.state, start: game.start, tbd: game.tbd, arena: game.arena, tv: game.tv,
    away: { abbrev: game.away, score: game.awayScore }, home: { abbrev: game.home, score: game.homeScore },
    period: r.period, periodType: r.periodType, maxRegulation: r.maxRegulation, seconds: r.seconds,
    // The break counts down too.
    running: !!r.running || !!r.intermission, intermission: !!r.intermission, taken: r.taken || 0,
    behind: r.behind || 0, pace: r.pace ?? 1
  }
}
