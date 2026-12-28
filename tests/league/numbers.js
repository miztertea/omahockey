// Moves the league's numbers, so that none is a real team's or player's: by an
// amount that's always the same for the same one, as it's in several answers.
const { hash } = require("./names")

const clamp = (value, low, high) => Math.max(low, Math.min(high, value))
// From -most to most, but never 0.
const step = (seed, most) => (hash(seed + "-") % 2 ? 1 : -1) * (1 + hash(seed) % most)

// A handful stays. What's near a round number stays near it, for the milestones.
function count(value, seed) {
  if (value <= 5) return value
  if (value < 100) return clamp(value + step(seed, 3), 6, 99)
  const over = value % 100, moved = over > 89 ? 91 + hash(seed) % 9 : 5 + (over + hash(seed) % 80) % 85
  return value - over + moved
}
const share = (value, seed) => value * (1 + step(seed, 30) / 1000)

// ---- Teams -------------------------------------------------------------------

// What's added to each one's wins and overtime losses. Nobody passes anybody in a
// division, as the bracket is in the same order.
const moves = new Map()
function learnRecords(standings) {
  const lowest = {}
  const ranked = [...standings].sort((a, b) => a.divisionSequence - b.divisionSequence)
  for (const { teamAbbrev, divisionName, conferenceName, wins, otLosses } of ranked) {
    const won = conferenceName === "Eastern" ? -2 : 2, points = 2 * (wins + won) + otLosses
    const over = [step(teamAbbrev.default, 1), 0, -1, -2]
      .find(more => otLosses + more >= 0 && points + more <= (lowest[divisionName] ?? 999)) ?? 0
    lowest[divisionName] = points + over
    moves.set(teamAbbrev.default, { won, over })
  }
}
function record(team, [wins, losses, over]) {
  const move = moves.get(team)
  if (!move || wins + losses + over < 15 || wins + move.won < 0) return [wins, losses, over]
  return [wins + move.won, losses - move.won - move.over, over + move.over]
}

// ---- Games -------------------------------------------------------------------

// A period's clock, some seconds off but for its first and last minutes.
const LATE = { 1: 19, 2: -23, 3: 14 }
function moveTime(seconds, period) {
  return Math.round(seconds + (LATE[period] ?? 0) * clamp(Math.min(seconds, 1200 - seconds) / 90, 0, 1))
}
const toSeconds = clock => clock.split(":").reduce((all, part) => all * 60 + Number(part), 0)
const toClock = seconds => [Math.floor(seconds / 60), seconds % 60].map(n => String(n).padStart(2, "0")).join(":")

function moveSpot(node, details, id) {
  const { xCoord: x, yCoord: y } = details, seed = id + ":" + node.eventId
  if (x === undefined || node.typeDescKey === "faceoff") return
  const end = Math.abs(x) < 89 ? 87 : 98
  details.xCoord = clamp(x + step(seed + "x", 4), -end, end)
  details.yCoord = clamp(y + step(seed + "y", 4), -40, 40)
}

// ---- All of them -------------------------------------------------------------

const COUNTS = { gamesPlayed: "games", goals: "goals", goalsToDate: "goals", assists: "assists", shots: "shots",
  pim: "pim", penaltyMinutes: "pim", plusMinus: "plusMinus", hits: "hits", blockedShots: "blocks", saves: "saves",
  shotsAgainst: "against", wins: "wins", so: "shutouts", shutouts: "shutouts", value: "value" }
const SHARES = new RegExp("^(ppPctg|pkPctg|faceoffWin.*Pctg|goals(For|Against)PerGamePlayed|gaa|goalsAgainstAv.*"
  + "|imperial|metric|offensiveZonePctg|percentile)$")
const GAME_STATS = ["hits", "blockedShots", "giveaways", "takeaways"]
// On every sweater another number, but for 27: it's on his back in goal.mp4.
const sweater = number => number > 0 ? (number * 37 + 7) % 98 + 1 : number
const isFinal = state => state === "OFF" || state === "FINAL"

function move(node, about = {}) {
  if (Array.isArray(node)) return node.map((item, at) => move(item, { ...about, at }))
  if (!node || typeof node !== "object") return node
  const inside = {
    ...about,
    id: node.gameType && node.id || about.id,
    who: node.playerId ?? node.player?.id ?? (node.sweaterNumber !== undefined ? node.id : null) ?? about.who,
    team: node.abbrev ?? node.team?.abbrev ?? about.team, period: node.periodDescriptor?.number ?? about.period
  }
  const { who, team, period } = inside, result = {}
  for (const [key, value] of Object.entries(node)) {
    // One game's are as they were: what's left of it is on the scoreboard too.
    const isGame = /^(last5Games|threeStars|linescore|shotsByPeriod)$/.test(key)
    result[key] = isGame ? value : move(value, { ...inside, about: key })
    if (typeof value !== "number" || isGame) continue
    const seed = `${who ?? team}:${about.about}`
    // Never more games than his team has had.
    if (key === "gamesPlayed" && who && value > 5 && value < 100) result[key] = value - hash(who + key) % 3
    else if (COUNTS[key] && who) result[key] = count(value, `${who}:${COUNTS[key]}`)
    else if (key === "value" || key === "shots") result[key] = count(value, `${seed}:${about.at}`)
    else if (SHARES.test(key)) {
      result[key] = share(value, seed + key.replace("metric", "imperial"))
      if (key === "percentile") result[key] = Math.min(result[key], 0.99)
    }
    else if (/^save(Pctg|Percentage)$/.test(key)) result[key] = value + step(`${who}:save`, 5) / 1000
    else if (/rank$/i.test(key)) result[key] = value < 3 ? value : clamp(value + step(seed + key, 2), 3, 32)
  }
  const has = (...keys) => keys.every(key => typeof node[key] === "number")
  if (has("goals", "assists", "points")) result.points = result.goals + result.assists
  if (has("wins", "losses", "otLosses") && !node.playerId) {
    [result.wins, result.losses, result.otLosses] =
      record(node.teamAbbrev?.default ?? team, [node.wins, node.losses, node.otLosses])
    result.points = 2 * result.wins + result.otLosses
    if (has("goalDifferential")) result.goalDifferential += step(team ?? node.teamAbbrev.default, 6)
  }
  if (/^\d+-\d+-\d+$/.test(node.record)) {
    const parts = node.record.split("-").map(Number)
    const moved = node.playerId ? [count(parts[0], who + ":wins"), ...parts.slice(1)] : record(team, parts)
    result.record = moved.join("-")
  }
  if (has("sweaterNumber")) result.sweaterNumber = sweater(node.sweaterNumber)
  if (has("heightInInches", "weightInPounds")) {
    const inches = node.heightInInches + step(who + "tall", 2), pounds = node.weightInPounds + step(who + "heavy", 9)
    Object.assign(result, { heightInInches: inches, heightInCentimeters: Math.round(inches * 2.54),
      weightInPounds: pounds, weightInKilograms: Math.round(pounds / 2.2046) })
  }
  if (node.birthDate) {
    const born = Date.parse(node.birthDate) + step(who + "born", 300) * 24 * 3600000
    result.birthDate = new Date(born).toISOString().slice(0, 10)
  }
  if (has("overallPick", "round")) result.overallPick = (node.round - 1) * 32 + 1 + hash(who + "pick") % 32

  if (GAME_STATS.includes(node.category)) {
    for (const side of ["awayValue", "homeValue"]) result[side] = count(node[side], about.id + node.category + side)
  }
  if (period <= 3 && /^\d\d:\d\d$/.test(node.timeInPeriod)) {
    const seconds = moveTime(toSeconds(node.timeInPeriod), period)
    result.timeInPeriod = toClock(seconds)
    if (node.timeRemaining) result.timeRemaining = toClock(1200 - seconds)
  }
  if (node.clock && period <= 3 && !node.clock.inIntermission) {
    const left = 1200 - moveTime(1200 - toSeconds(node.clock.timeRemaining), period)
    result.clock = { ...node.clock, timeRemaining: toClock(left), secondsRemaining: left }
  }
  const { details } = node
  if (details && node.eventId) {
    moveSpot(node, result.details, inside.id)
    for (const [player, total, kind] of [["scoringPlayerId", "scoringPlayerTotal", "goals"],
      ["assist1PlayerId", "assist1PlayerTotal", "assists"], ["assist2PlayerId", "assist2PlayerTotal", "assists"]]) {
      if (details[total]) result.details[total] = count(details[total], `${details[player]}:${kind}`)
    }
  }
  // Another game's score: as many more for both, so whoever won did. The recorded
  // one's is a goal at a time.
  if (isFinal(node.gameState) && node.id !== about.recorded && node.homeTeam?.score >= 0) {
    const more = hash(node.id + "score") % 3
    for (const side of ["awayTeam", "homeTeam"]) result[side].score += more
  }
  return result
}

// The same for the old playoffs as they come with the plugin, see data/Springs.js:
// each game is six numbers, the third and fourth of them its score.
function moveSpring([year, titles, series, mvp, scorer, clincher]) {
  const games = (letter, all) => all.map((value, i) =>
    i % 6 === 2 || i % 6 === 3 ? value + hash(`${year}${letter}${Math.floor(i / 6)}`) % 3 : value)
  const again = clincher && [...clincher]
  if (again?.[3]) again[3] = toClock(moveTime(toSeconds(again[3]), 1))
  const best = scorer && [...scorer]
  if (best?.[3]) best[3] = count(best[3], year + "scorer")
  return [year, titles, series.map(one => [...one.slice(0, -1), games(one[0], one.at(-1))]), mvp, best, again]
}

module.exports = { learnRecords, move, moveSpring, sweater }
