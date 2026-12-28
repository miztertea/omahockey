.pragma library
.import "Game.js" as Game

// The game by period, from a reading in Game.js.

// { periods: [{ period, periodType, maxRegulation }], away: { goals, shots }, home }:
// goals and shots have a number for each period, or null for one that hasn't
// started, or that nobody has told us about yet. All of overtime is one, and a
// shootout is a goal for whoever won it.
function table(game) {
  const { maxRegulation, period, periodType, events, marks } = game
  const last = Math.max(period, ...events.map(event => event.period))
  const isShootout = periodType === "SO", extra = maxRegulation + 1
  const periods = Array.from({ length: maxRegulation }, (_, i) => ({ period: i + 1, periodType: "REG", maxRegulation }))
  if (last >= extra) periods.push({ period: extra, periodType: "OT", maxRegulation })
  if (isShootout) periods.push({ period: extra + 1, periodType: "SO", maxRegulation })

  // The scores are in before the plays are.
  const known = game.feed !== "scores"
  const count = (list, wanted) => list.filter(({ period }) => Math.min(period, extra) === wanted).length
  const line = (side, other) => {
    const { abbrev, score } = game[side]
    const won = Game.isFinal(game.state) ? Number(score > game[other].score) : null
    const goals = events.filter(({ kind, team }) => kind === "goal" && team === abbrev)
    const shots = marks.filter(mark => mark.side === side && (mark.kind === "goal" || mark.kind === "shot"))
    const inEach = (list, shootout) => periods.map(({ period: number, periodType: type }) =>
      !known || number > last && type !== "SO" ? null : type === "SO" ? shootout : count(list, number))
    return { goals: inEach(goals, won), shots: inEach(shots, null) }
  }
  return { periods, away: line("away", "home"), home: line("home", "away") }
}

// The goals, each with the score it made it, [away, home].
function goals(game) {
  const score = [0, 0]
  return game.events.filter(({ kind }) => kind === "goal").map(goal => {
    score[goal.team === game.home.abbrev ? 1 : 0]++
    return Object.assign({}, goal, { score: score.slice() })
  })
}
