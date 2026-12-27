.pragma library
.import "Clean.js" as Clean

// Who is about to reach a round number, and who just did. One of them:
//   { player, who, team, kind, playoffs, now, target }
// with now as of before tonight's game.

// The league's name for each, ours, and the count it goes by.
const KINDS = [
  { milestone: "Goals", kind: "goals", count: "goals" }, { milestone: "Assists", kind: "assists", count: "assists" },
  { milestone: "Points", kind: "points", count: "points" }, { milestone: "Wins", kind: "wins", count: "wins" },
  { milestone: "Games Played", kind: "games", count: "gamesPlayed" },
  { milestone: "Shutouts", kind: "shutouts", count: "so" }
]
// How close is worth a mention.
const NEAR = { goals: 3, assists: 3, points: 3, games: 1, wins: 2, shutouts: 1 }

const HOUR = 3600000

// stats/rest/en/milestones/skaters and /goalies. null without either.
function parse(skaters, goalies) {
  const pages = [skaters, goalies].map(Clean.parseJson)
  if (!pages.every(page => Array.isArray(page?.data))) return null
  return pages.reduce((all, page) => all.concat(Clean.list(page.data, 2000).map(read).filter(Boolean)), [])
}

function read(raw) {
  const { kind, count } = KINDS.find(k => k.milestone === raw?.milestone) ?? {}
  const player = Clean.id(raw?.playerId), team = Clean.abbrev(raw?.teamAbbrev)
  const target = Clean.integer(raw?.milestoneAmount, 5000), now = Clean.integer(raw?.[count], 5000)
  if (!kind || !player || !team || now >= target) return null
  return { player, who: Clean.name(raw.lastName), team, kind, playoffs: raw.gameTypeId === 3, now, target }
}

// Those that count in a game: the league's number for one says what it is.
function counting(list, id) {
  const type = id.slice(4, 6)
  return type === "02" || type === "03" ? list.filter(({ playoffs }) => playoffs === (type === "03")) : []
}

// The two of a team's who are closest, with a picture.
function near(list, id, team) {
  const left = ({ now, target }) => target - now, year = Number(id.slice(0, 4))
  const photo = player => `https://assets.nhle.com/mugs/nhl/${year}${year + 1}/${team}/${player}.png`
  return counting(list, id).filter(m => m.team === team && left(m) <= NEAR[m.kind])
    .sort((a, b) => left(a) - left(b) || b.target - a.target).slice(0, 2)
    .map(m => Object.assign({ photo: photo(m.player) }, m))
}

// What a player has done in a game so far.
function done({ kind, player }, game) {
  const goals = game.events.filter(e => e.kind === "goal")
  const scored = goals.filter(e => e.player === player).length
  const helped = goals.filter(e => e.assists.some(assist => assist.player === player)).length
  return { goals: scored, assists: helped, points: scored + helped }[kind] ?? 0
}

// The ones reached between two readings of a game. Only from a list made
// shortly before it: a later one may have some of the game in it already.
function reached(list, at, previous, game) {
  if (at >= game.start || at < game.start - 12 * HOUR) return []
  const there = (m, reading) => m.now + done(m, reading) >= m.target
  return counting(list, game.id).filter(m => there(m, game) && !there(m, previous))
}
