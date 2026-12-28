.pragma library
.import "Cache.js" as Cache
.import "Clean.js" as Clean
.import "Game.js" as Game
.import "Schedule.js" as Schedule

// The whole season's games, and when the league last told us of each day:
//   { games, ages: { "2027-01-16": ms }, end }
// It comes in pages of a week, and end is the day after the last, once that's
// known. So nothing is asked for again before it can have changed.

const HOUR = 3600000
const MAX_GAMES = 3000, MAX_DAYS = 400
const NOTHING = { games: [], ages: {}, end: "" }

function shift(day, days) {
  const [year, month, date] = day.split("-").map(Number)
  return new Date(Date.UTC(year, month - 1, date + days)).toISOString().slice(0, 10)
}

// From September, with the first games that don't count.
function begin(today) {
  const [year, month] = today.split("-").map(Number)
  return (month < 9 ? year - 1 : year) + "-09-01"
}

// The season with a page of it laid in: what it has of those days is all there is.
function withPage(season, from, page, today, now) {
  const until = page.next > from ? page.next : shift(from, 7), first = begin(today), ages = {}
  const isKept = day => day >= first && (day < from || day >= until)
  Object.keys(season.ages).filter(isKept).forEach(day => { ages[day] = season.ages[day] })
  for (let day = from, i = 0; day < until && i < MAX_DAYS; day = shift(day, 1), i++) ages[day] = now
  return {
    games: Schedule.join([season.games.filter(({ day }) => isKept(day)), page.games], MAX_GAMES), ages,
    end: !page.next && until > today ? until : season.end > until || until <= today ? season.end : ""
  }
}

const isDone = game => Game.isFinal(game.state) || Game.isCalledOff(game.state)
function nextDay({ games }, today) { return games.find(game => game.day >= today && !isDone(game))?.day }

// The days the lists are about: two weeks back, for the latest results, and
// three on from the next game.
function near(season, today) { return [shift(today, -14), shift(nextDay(season, today) ?? today, 21)] }

// The first day in there that's worth asking about, or "". One that's over
// stays as it is, and the further off, the less it changes. The week from today
// comes with the league's own current page.
function due(season, today, from, until, now) {
  const open = {}
  season.games.filter(game => !isDone(game)).forEach(({ day }) => { open[day] = true })
  const isDue = day => {
    const age = now - season.ages[day]
    if (!(age >= 0)) return true
    if (day < today) return !!open[day] && age > HOUR
    return day >= shift(today, 7) && age > (day < shift(today, 21) ? 12 : 72) * HOUR
  }
  const last = season.end && season.end < until ? season.end : until
  for (let day = from; day < last; day = shift(day, 1)) if (isDue(day)) return day
  return ""
}
// In the lists, or anywhere. With no game ahead, on to wherever the next one is.
function dueNear(season, today, now) {
  const [from, until] = near(season, today)
  return due(season, today, from, nextDay(season, today) ? until : shift(today, MAX_DAYS), now)
}
function dueAnywhere(season, today, now) { return due(season, today, begin(today), shift(today, MAX_DAYS), now) }

// ---- On disk ---------------------------------------------------------------

// Without the channels, which take half the room: those near have them.
const KEYS = ["id", "day", "start", "state", "tbd", "away", "home", "awayScore", "homeScore", "extra", "arena"]

function write({ games, ages, end }) {
  return JSON.stringify({ version: 1, ages, end, games: games.map(game => KEYS.map(key => game[key])) })
}

function read(text, now) {
  const data = Clean.parseJson(text)
  if (data?.version !== 1) return NOTHING
  const ages = {}
  Object.entries(data.ages ?? {}).slice(0, MAX_DAYS).filter(([day, at]) => Clean.day(day) && at > 0 && at <= now)
    .forEach(([day, at]) => { ages[day] = at })
  const games = Clean.list(data.games, MAX_GAMES).filter(Array.isArray).map(row => {
    const game = {}
    KEYS.forEach((key, i) => { game[key] = row[i] })
    return Cache.rested(game)
  }).filter(Boolean)
  return { games: Schedule.join([games], MAX_GAMES), ages, end: Clean.day(data.end) }
}
