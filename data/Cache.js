.pragma library
.import "Clean.js" as Clean
.import "Game.js" as Game
.import "Playoffs.js" as Playoffs
.import "Schedule.js" as Schedule
.import "Standings.js" as Standings

// What was known when the shell last ran, so there's something to show before
// the network is up. The file is checked like anything from outside.

const DAY = 24 * 3600000
const VERSION = 1

function write(games, standings, playoffs, now) {
  return JSON.stringify({ version: VERSION, saved: now, games, standings, playoffs })
}

// A game that was live then has moved on: back to "should be on", which gets it
// fetched before it's shown.
function rested(raw) {
  const game = Schedule.clean(raw)
  return Game.isLive(game?.state) ? Object.assign(game, { state: "FUT", awayScore: 0, homeScore: 0 }) : game
}

// { games, standings, playoffs }, or null if it's no use.
function read(text, now) {
  const data = Clean.parseJson(text)
  if (!data || data.version !== VERSION || !Array.isArray(data.games)) return null
  const age = now - data.saved
  if (!(age >= -DAY && age < 30 * DAY)) return null

  const games = Clean.list(data.games, Schedule.MAX_GAMES).map(rested).filter(Boolean)
  return {
    games: Schedule.join([games]),
    standings: Standings.cleanTable(data.standings),
    playoffs: Playoffs.clean(data.playoffs)
  }
}
