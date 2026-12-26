.pragma library
.import "Clean.js" as Clean
.import "Game.js" as Game
.import "Playoffs.js" as Playoffs
.import "Schedule.js" as Schedule
.import "Teams.js" as Teams

// What was known when the shell last ran, so there's something to show before
// the network is up. The file is checked like anything from outside.

const DAY = 24 * 3600000
const VERSION = 1

function write(games, records, playoffs, now) {
  return JSON.stringify({ version: VERSION, saved: now, games, records, playoffs })
}

// { games, records, playoffs }, or null if it's no use.
function read(text, now) {
  const data = Clean.parseJson(text)
  if (!data || data.version !== VERSION || !Array.isArray(data.games)) return null
  const age = now - data.saved
  if (!(age >= -DAY && age < 30 * DAY)) return null

  // A game that was live then has moved on: back to "should be on", which gets
  // it fetched before it's shown.
  const games = Clean.list(data.games, Schedule.MAX_GAMES).map(Schedule.clean).filter(Boolean)
    .map(game => Game.isLive(game.state) ? Object.assign(game, { state: "FUT", awayScore: 0, homeScore: 0 }) : game)
  const records = {}
  Teams.TEAMS.forEach(({ abbrev }) => {
    const record = Clean.matching((data.records || {})[abbrev], /^\d{1,2}-\d{1,2}-\d{1,2}$/)
    if (record) records[abbrev] = record
  })
  return { games: Schedule.join([games]), records, playoffs: Playoffs.clean(data.playoffs) }
}
