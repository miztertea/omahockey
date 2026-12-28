.pragma library
.import "Clean.js" as Clean
.import "Events.js" as Events
.import "Plays.js" as Plays
.import "Shots.js" as Shots

// One game as the league last reported it. A reading, from either feed:
//   { id, state, start, away: { abbrev, score, shots }, home: {...},
//     period, periodType, maxRegulation, seconds, running, intermission, taken,
//     behind, pace, situation, shootout, events, marks, goalies, best, plays, radio }
// seconds is what was left on the clock when it was taken, see secondsLeft. From
// situation on, it all comes only from the play-by-play; see Shots.js for the
// marks, goalies and best, and Plays.js. radio is a link to each team's own
// broadcast, or "".

const MAX_PLAYS = 1500
const PERIOD_SECONDS = 1200
const OVERTIME_SECONDS = 300
// A clock may hurry, but not race.
const MAX_PACE = 3

function isLive(state) { return state === "LIVE" || state === "CRIT" }
function isFinal(state) { return state === "FINAL" || state === "OFF" }
function isAhead(state) { return state === "FUT" || state === "PRE" }
function isCalledOff(state) { return state === "PPD" || state === "SUSP" || state === "CNCL" }

// A postponed game keeps gameState "FUT": the schedule state says it's off.
function stateOf(raw) {
  const schedule = Clean.gameState(raw.gameScheduleState)
  return isCalledOff(schedule) ? schedule : Clean.gameState(raw.gameState)
}

// ---- Parsing ---------------------------------------------------------------

// gamecenter/<id>/play-by-play
function parsePlayByPlay(text) { return read(Clean.parseJson(text)) }

// score/<day>: every game that day, without what only the play-by-play has.
function parseScores(text) {
  const data = Clean.parseJson(text)
  return data && Array.isArray(data.games) ? Clean.list(data.games, 40).map(read).filter(Boolean) : null
}

function read(raw) {
  if (!raw) return null
  const team = t => ({ id: t.id, abbrev: Clean.abbrev(t.abbrev) })
  const away = raw.awayTeam || {}, home = raw.homeTeam || {}
  const teams = { away: team(away), home: team(home) }
  const id = Clean.id(raw.id)
  if (!id || !teams.away.abbrev || !teams.home.abbrev) return null

  const clock = raw.clock || {}, period = raw.periodDescriptor || {}
  const maxRegulation = Clean.integer(period.maxRegulationPeriods, 5) || 3
  const plays = Array.isArray(raw.plays) ? raw.plays.slice(-MAX_PLAYS).filter(Boolean) : []
  const players = Events.rosterOf(raw.rosterSpots)
  const side = (t, abbrev) => ({ abbrev, score: Clean.integer(t.score, 99), shots: Clean.integer(t.sog, 199) })
  return {
    id, maxRegulation,
    state: stateOf(raw),
    start: Clean.time(raw.startTimeUTC),
    away: side(away, teams.away.abbrev),
    home: side(home, teams.home.abbrev),
    period: Clean.integer(period.number, 20),
    periodType: Clean.periodType(period.periodType),
    seconds: Clean.integer(clock.secondsRemaining, 3600),
    running: clock.running === true,
    intermission: clock.inIntermission === true,
    situation: delayedPenalty(plays, teams, raw.situation, id) || situation(plays, teams, raw.situation, id),
    shootout: shootout(plays, teams),
    events: Events.fromPlays(plays, players, teams, maxRegulation),
    marks: Shots.marks(plays, players, teams),
    goalies: Shots.goalies(plays, players, teams),
    best: Shots.best(plays, players, teams),
    plays: Plays.called(plays, players, teams, maxRegulation),
    radio: { away: radio(away), home: radio(home) }
  }
}

function radio(team) { return Clean.matching(team.radioLink, /^https:\/\/[\w.-]+\/[\w\/.-]{1,120}\.m3u8$/) }

// ---- The situation on the ice ----------------------------------------------

// { side, kind, abbrev, strength, seconds, asOf }, or null at even strength. asOf is
// when the play was that it's from, in seconds of hockey, if it is. kind:
//   "PP"  a power play for side, with seconds left or -1
//   "EN"  side pulled its goalie for an extra attacker
//   "DP"  a delayed penalty is coming to the other side
//   ""    neither side's: four on four

function situation(plays, teams, raw, id) {
  const live = raw && typeof raw === "object" ? raw : {}
  // The feed's own, when it has one; otherwise the one on the latest play,
  // which is how a pulled goalie at even strength shows.
  const ice = live.situationCode ? Events.onIce(live.situationCode) : latestOnIce(plays, id)
  if (!ice) return null
  const away = ice.away.skaters, home = ice.home.skaters
  const strength = side => side === "away" ? away + "v" + home : home + "v" + away
  const make = (kind, side, seconds) => ({
    kind, side, seconds, asOf: ice.asOf, abbrev: side ? teams[side].abbrev : "", strength: strength(side)
  })

  if (!ice.away.goalie || !ice.home.goalie) return make("EN", ice.away.goalie ? "home" : "away", -1)
  const called = side => {
    const descriptions = live[side + "Team"]?.situationDescriptions
    return Clean.list(descriptions, 4).some(d => String(d).toUpperCase() === "PP")
  }
  const seconds = Clean.integer(live.secondsRemaining, 600) || -1
  // Full strength, and overtime's three on three.
  if (away === home && (away === 5 || away === 3)) return null
  if (called("home") || home > away) return make("PP", "home", seconds)
  if (called("away") || away > home) return make("PP", "away", seconds)
  return make("", "", -1)
}

function latestOnIce(plays, id) {
  const last = plays[plays.length - 1]
  // By then they're leaving the ice.
  if (["period-end", "game-end"].includes(last?.typeDescKey)) return null
  for (let i = plays.length - 1; i >= 0; i--) {
    const { situationCode, periodDescriptor, timeRemaining } = plays[i], ice = Events.onIce(situationCode)
    if (!ice) continue
    const [minutes, seconds] = Clean.periodTime(timeRemaining).split(":").map(Number)
    const { number, periodType } = periodDescriptor ?? {}
    ice.asOf = hockeyTime({ id, period: Clean.integer(number, 20), periodType }, minutes * 60 + seconds)
    // After a penalty call or a goal the goalie goes straight back in, but
    // the whistle's play still has the extra attacker on.
    if (last.typeDescKey === "penalty" || last.typeDescKey === "goal") {
      [ice.away, ice.home].filter(side => !side.goalie).forEach(side => {
        side.goalie = 1
        side.skaters = Math.max(3, side.skaters - 1)
      })
    }
    return ice
  }
  return null
}

// On from the referee's raised arm until the whistle.
const WHISTLES = ["stoppage", "penalty", "goal", "faceoff", "period-end", "game-end"]

function delayedPenalty(plays, teams, raw, id) {
  for (let i = plays.length - 1; i >= 0; i--) {
    if (WHISTLES.includes(plays[i].typeDescKey)) return null
    if (plays[i].typeDescKey !== "delayed-penalty") continue
    const guilty = Events.sideOf(plays[i].details?.eventOwnerTeamId, teams)
    if (!guilty) return null
    const side = guilty === "away" ? "home" : "away", now = situation(plays, teams, raw, id)
    return {
      kind: "DP", side, seconds: -1, abbrev: teams[side].abbrev,
      strength: now?.kind === "EN" && now.side === side ? now.strength : ""
    }
  }
  return null
}

const ATTEMPTS = ["goal", "shot-on-goal", "missed-shot", "failed-shot-attempt"]

// Each side's attempts in order, true for a goal; null when there's been no
// shootout.
function shootout(plays, teams) {
  const taken = plays.filter(play => play.periodDescriptor?.periodType === "SO")
  if (!taken.length) return null
  const by = side => taken
    .filter(play => ATTEMPTS.includes(play.typeDescKey)
      && Events.sideOf(play.details?.eventOwnerTeamId, teams) === side)
    .map(play => play.typeDescKey === "goal").slice(0, 30)
  return { away: by("away"), home: by("home") }
}

// ---- One reading against another -------------------------------------------

// Seconds of hockey with so many left in a period. An overtime is short, but not in
// the playoffs, which are the 03 in a game's id.
function hockeyTime({ id, period, periodType }, left) {
  const length = periodType === "OT" && id.slice(4, 6) !== "03" ? OVERTIME_SECONDS : PERIOD_SECONDS
  return period * PERIOD_SECONDS + length - Math.min(length, left)
}

// How far a game is, to tell which of two readings is newer.
function progress(game) {
  if (isFinal(game.state)) return Infinity
  if (!isLive(game.state)) return -1
  // In an intermission the clock counts down the break: the period is over.
  return hockeyTime(game, game.intermission ? 0 : game.seconds)
}

// The two feeds are cached apart, so going from one to the other can step back
// in time, and would celebrate a goal twice. Within one feed a step back is
// real: a clock put back after a review.
function isStale(previous, next) {
  return !!previous && previous.feed !== next.feed && progress(next) < progress(previous)
}

// ---- The clock -------------------------------------------------------------

// Every clock there is goes by secondsLeft: the scorebug's, the bar's, and those
// in the menu and the lists.

// Whether it counts on by itself between readings. The league says running:
// false in an intermission, but the break counts.
function counts(game) { return isLive(game.state) && !!(game.running || game.intermission) }
// By the game's own clock, which runs at the pace headFor gave it. A copy comes
// every 20 seconds or so: once it's old the clock waits for the next one, as nobody
// knows what it did. A break goes on.
const OLD_AFTER = 60
function sinceTaken(game, now) {
  if (!counts(game)) return 0
  const since = Math.max(0, now - game.taken) / 1000
  return (game.intermission ? since : Math.min(since, OLD_AFTER)) * (game.pace ?? 1)
}

// Whether the score can be another by now, with nothing heard for so long.
function isOld({ state, taken }, now) { return isLive(state) && taken > 0 && now - taken > OLD_AFTER * 1000 }

// Seconds on a reading's clock by now. One that's behind the league's runs at
// half again the speed until it has caught up.
function secondsLeft(game, now) {
  const since = sinceTaken(game, now)
  return Math.max(0, game.seconds - since - Math.min(game.behind || 0, since / 2))
}
// And in its power play, or -1.
function penaltyLeft(game, now) {
  const seconds = game.situation?.seconds ?? -1
  return seconds < 0 ? -1 : Math.max(0, seconds - sinceTaken(game, now))
}

// With an overtime winner the clock can be at 0 for a while before the goal is in.
// It stays where it was then.
function holdOvertime(previous, next) {
  if (previous?.periodType !== "OT" || next.periodType !== "OT" || next.intermission || next.seconds) return
  if (previous.seconds > 30 + 2 * (next.taken - previous.taken) / 1000) next.seconds = previous.seconds
}

// Makes a new reading's clock go on from the last one's without a jump, unless
// it's really somewhere else. A copy can be older than it says, and a break only
// runs down, so there a reading above ours is wrong, and below, we're behind.
function goOnFrom(previous, next, now) {
  if (!previous || !counts(previous) || !counts(next)) return
  if (previous.period !== next.period || previous.intermission !== next.intermission) return
  const seconds = secondsLeft(previous, now), above = secondsLeft(next, now) - seconds
  if (Math.abs(above) < (next.intermission ? 60 : 2)) {
    // As of when it was taken, like everything else in it.
    const since = sinceTaken(next, now), hurry = next.intermission && above < 0 ? since / 2 : 0
    next.behind = next.intermission && above < 0 ? hurry - above : 0
    next.seconds = seconds + since + hurry
  }
  const ours = penaltyLeft(previous, now), theirs = penaltyLeft(next, now)
  if (ours >= 0 && theirs >= 0 && Math.abs(ours - theirs) < 2) next.situation.seconds += ours - theirs
}

// The reading that's up, with its clock on the way to where the next one has it
// by the time that's due: it gets there without guessing, or a jump. A break just
// runs down, see goOnFrom.
function headFor(game, next, now) {
  const wait = (next.taken - now) / 1000, seconds = secondsLeft(game, now)
  if (!isLive(game.state) || game.intermission || wait <= 0) return game
  // Before a break the period runs out first.
  const isOut = next.intermission || next.period !== game.period
  const pace = Math.min(MAX_PACE, isOut ? Math.max(1, seconds / wait) : Math.max(0, seconds - next.seconds) / wait)
  const situation = game.situation && Object.assign({}, game.situation, { seconds: penaltyLeft(game, now) })
  return Object.assign({}, game, { seconds, situation, pace, taken: now, running: pace > 0 })
}

// The sides that scored in between. Not the point a shootout win adds.
function goalsBetween(previous, next) {
  if (!previous || previous.id !== next.id || next.periodType === "SO") return []
  return ["away", "home"].filter(side => next[side].score > previous[side].score)
}

function wentToOvertime(previous, next) {
  return isLive(next.state) && previous.periodType === "REG" && next.periodType === "OT"
}

// Any but the first, which is the puck drop, and overtime.
function startedPeriod(previous, next) {
  return isLive(previous.state) && isLive(next.state) && next.periodType === "REG" && next.period > 1
    && !next.intermission && (previous.intermission || previous.period < next.period)
}

// The latest there was: whose, when it's up, in seconds of hockey, and their score
// at the time. As it ends, by the clock or with a goal, the league stops saying how
// long, and the latest play can be from before that.
// With nobody saying so at all, it's as good as up at that play.
function powerPlay(previous, next) {
  const { kind, side, seconds, asOf } = next.situation ?? {}, last = previous?.powerPlay ?? null
  if (kind !== "PP" || last?.side === side && asOf < last.until) return last
  return { side, until: seconds < 0 ? asOf ?? progress(next) : progress(next) + seconds, score: next[side].score }
}
function isPowerPlayOver(game) {
  const { situation, powerPlay } = game
  return situation?.kind === "PP" && situation.asOf < powerPlay.until
    && (progress(game) >= powerPlay.until || game[powerPlay.side].score > powerPlay.score)
}
// The side that just went on one, or "". A copy can leave it out, and a goalie can
// come off and go back in, so one that's up when the last one was is the same. The
// league has been 15 seconds off about when that is. After a goal, more than that is
// another one: a new penalty then ends soon after the last one would have.
function wentOnPowerPlay(previous, next) {
  const { kind, side } = next.situation ?? {}, before = previous.situation, last = previous.powerPlay
  if (kind !== "PP" || before?.kind === kind && before.side === side) return ""
  if (last?.side !== side) return side
  return Math.abs(last.until - next.powerPlay.until) <= (next[side].score > last.score ? 15 : 30) ? "" : side
}

// Who fought whom, the away side's first. It takes two: the other's penalty can
// come in later, or never.
function fights({ events, away }) {
  const fighters = events.filter(e => e.what === "Fighting"), isAway = e => e.team === away.abbrev
  return fighters.filter(isAway).map(one => {
    const then = fighters.filter(e => e.period === one.period && e.time === one.time)
    const other = then.filter(e => !isAway(e))[then.filter(isAway).indexOf(one)]
    return other ? one.who + " – " + other.who : ""
  }).filter(Boolean)
}

// The rest of what happened in between: { kind, side, about }, with the side it's
// about, or "", and who, or for a break the reading with the period that ended.
function moments(previous, next) {
  if (!isLive(previous.state) || !isLive(next.state)) return []
  const found = [], add = (kind, side = "", about = "") => found.push({ kind, side, about })
  if (next.intermission && !previous.intermission) add("break", "", previous)
  if (next.periodType === "SO" && previous.periodType !== "SO") add("shootout")
  // The scores don't say who, or how many are on the ice.
  if (previous.feed !== "game" || next.feed !== "game") return found

  const { kind, side } = next.situation ?? {}
  if (kind === "EN" && !(previous.situation?.kind === kind && previous.situation.side === side)) add("pulled", side)
  const goals = ({ events }, player) => events.filter(e => e.kind === "goal" && e.player === player).length
  const scorers = next.events.filter(e => e.kind === "goal" && e.player)
  scorers.filter(({ player }, i) => scorers.findIndex(e => e.player === player) === i)
    .filter(({ player }) => goals(next, player) >= 3 && goals(previous, player) < 3)
    .forEach(({ team, who }) => add("hatTrick", team === next.home.abbrev ? "home" : "away", who))
  const before = fights(previous)
  fights(next).filter(who => !before.includes(who)).forEach(who => add("fight", "", who))
  return found
}

// Who scored a side's latest goal, or "" while the list of goals hasn't caught
// up with the score.
function lastScorer(game, side) {
  const goals = game.events.filter(e => e.kind === "goal" && e.team === game[side].abbrev)
  return goals.length && goals.length === game[side].score ? goals[goals.length - 1].who : ""
}
