.pragma library
.import "Clean.js" as Clean
.import "Events.js" as Events
.import "Plays.js" as Plays
.import "Shots.js" as Shots

// One game as the league last reported it. A reading, from either feed:
//   { id, state, start, away: { abbrev, score, shots }, home: {...},
//     period, periodType, maxRegulation, seconds, running, intermission, taken, clock,
//     whistles, situation, shootout, events, marks, goalies, best, plays, radio }
// seconds is what was left on the clock when it was taken, and clock what it does on
// the screen, see plan. whistles is what was left at each in this period. From
// whistles on, it all comes only from the play-by-play; see Shots.js for the
// marks, goalies and best, and Plays.js. radio is a link to each team's own
// broadcast, or "".

const MAX_PLAYS = 1500
const PERIOD_SECONDS = 1200
const OVERTIME_SECONDS = 300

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
    whistles: whistles(plays, Clean.integer(period.number, 20)),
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

function secondsOf(time) {
  const [minutes, seconds] = Clean.periodTime(time).split(":").map(Number)
  return minutes * 60 + seconds
}

function latestOnIce(plays, id) {
  const last = plays[plays.length - 1]
  // By then they're leaving the ice.
  if (["period-end", "game-end"].includes(last?.typeDescKey)) return null
  for (let i = plays.length - 1; i >= 0; i--) {
    const { situationCode, periodDescriptor, timeRemaining } = plays[i], ice = Events.onIce(situationCode)
    if (!ice) continue
    const { number, periodType } = periodDescriptor ?? {}
    ice.asOf = hockeyTime({ id, period: Clean.integer(number, 20), periodType }, secondsOf(timeRemaining))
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

function whistles(plays, period) {
  return plays.filter(play => WHISTLES.includes(play.typeDescKey) && play.periodDescriptor?.number === period)
    .map(play => secondsOf(play.timeRemaining))
}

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
function periodLength({ id, periodType }) {
  return periodType === "OT" && id.slice(4, 6) !== "03" ? OVERTIME_SECONDS : PERIOD_SECONDS
}
function hockeyTime(game, left) {
  const length = periodLength(game)
  return game.period * PERIOD_SECONDS + length - Math.min(length, left)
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
// in the menu and the lists. It does what the one in the arena does: a second at a
// time, or stand still.

// Whether the league's clock is on. It says running: false in an intermission, but
// the break counts.
function counts(game) { return isLive(game.state) && !!(game.running || game.intermission) }
// Nobody knows what it did after a minute without news, so then it waits. A break
// goes on.
const OLD_AFTER = 60

// Whether the score can be another by now, with nothing heard for so long.
function isOld({ state, taken }, now) { return isLive(state) && taken > 0 && now - taken > OLD_AFTER * 1000 }

// A clock is a list of legs, in order: { seconds, since, until }, from since so many seconds
// left, on their way to until, and there it stands until the next leg's since.
function legAt(legs, now) { return legs.filter(leg => leg.since <= now).pop() ?? legs[0] }
function reach({ seconds, since, until }) { return since + (seconds - until) * 1000 }
// A reading's clock by itself, for one that nothing was planned for.
function ownClock(game) {
  const { seconds, taken } = game
  return { seconds, since: taken, until: !counts(game) ? seconds : game.intermission ? 0 : seconds - OLD_AFTER }
}
function secondsLeft(game, now) {
  const { seconds, since, until } = legAt(game.clock ?? [ownClock(game)], now)
  return Math.max(0, until, seconds - Math.max(0, now - since) / 1000)
}
// When the clock next gets to where it stands.
function standsAt(game, now) { return (game.clock ?? []).map(reach).find(at => at > now) ?? Infinity }
// And in its power play, or -1. It ends at a set time on that clock. Until the clock
// gets to where it is, it shows most: what it had at the call, or has shown since.
function penaltyLeft(game, now) {
  const { seconds = -1, most = seconds } = game.situation ?? {}
  return seconds < 0 ? -1 : Math.max(0, Math.min(most, seconds - (game.seconds - secondsLeft(game, now))))
}

// With an overtime winner the clock can be at 0 for a while before the goal is in.
// It stays where it was then.
function holdOvertime(previous, next) {
  if (previous?.periodType !== "OT" || next.periodType !== "OT" || next.intermission || next.seconds) return
  if (previous.seconds > 30 + 2 * (next.taken - previous.taken) / 1000) next.seconds = previous.seconds
}

// What every copy of a live game has said about its clock: at is when it was published.
// This period and the one before are kept.
function addReading(tape, game, at) {
  const { period, seconds, running, whistles = [] } = game
  // Stopped with more left than we heard before: the league put time back on, and those had it wrong.
  // The scores can lag behind a game's own feed, so they only put their own readings right.
  const isUnder = r => !running && r.period === period && r.seconds < seconds && r.at <= at
    && (game.feed === "game" || r.feed === game.feed)
  return tape.filter(r => r.period >= period - 1).map(r => isUnder(r) ? Object.assign({}, r, { seconds }) : r)
    .concat({ at, period, seconds, running, whistles, feed: game.feed })
}

// What was left at each stop there has been in the game's period, the most first. Those within
// 2 seconds of each other are one.
function stopsOf(tape, game) {
  const list = tape.filter(r => r.period === game.period)
  const marked = list.filter(r => r.whistles.length).pop()?.whistles ?? []
  const all = [periodLength(game), ...marked, ...list.filter(r => !r.running).map(r => r.seconds)]
  return all.sort((a, b) => b - a).filter((left, i) => !i || all[i - 1] - left > 2)
}

// From each stop to the next, and when play goes on from it on our clock: as early as any
// reading has it, and the delay after that.
function stretchesOf(list, stops, delay) {
  return stops.map((from, i) => {
    const to = stops[i + 1]
    const zero = Math.min(...list.map(r => r.seconds <= to ? r.at + to * 1000
      : r.running && r.seconds < from - 2 ? r.at + r.seconds * 1000 : Infinity))
    return { from, to, start: Math.floor((zero - from * 1000 + delay) / 1000) * 1000 }
  })
}

// What a live game's clock does from now on. previous is the reading that has been on the
// screen, or null to start afresh, and game the one that goes on it. delay is in ms. While it
// counts nothing changes it; it's only put right where it stands.
function plan(tape, previous, game, delay, now) {
  if (!isLive(game.state)) return null
  // After a sleep or a lost network too it goes on from where it is: it's put right once it stands.
  const isNew = !previous?.clock || !isLive(previous.state) || previous.period !== game.period
    || previous.intermission !== game.intermission
  if (game.intermission) {
    const theirs = secondsLeft({ clock: [ownClock(game)] }, now)
    let seconds = isNew ? theirs : secondsLeft(previous, now)
    // It can be extended, and a copy can be older than it says.
    if (seconds - theirs >= 5 || theirs - seconds >= 60) seconds = theirs
    return [{ seconds, since: now, until: 0 }]
  }

  const list = tape.filter(r => r.period === game.period), stops = stopsOf(list, game)
  // With no stop to head for, it waits a minute of play past the last news.
  const lowest = Math.min(game.seconds, ...list.map(r => r.seconds)), floor = Math.max(0, lowest - OLD_AFTER)
  const stretches = stretchesOf(list, stops, delay)
  // The one play is in by now, as far as anybody knows. Afresh, it's at least the one the copy is from.
  const current = Math.max(stretches.map(s => s.start <= now).lastIndexOf(true),
    isNew ? stops.filter(stop => stop >= game.seconds).length - 1 : -1)
  const leftAt = (s, at) => Math.max(s.to ?? floor, Math.min(s.from, s.from - Math.round((at - s.start) / 1000)))
  const stand = (left, since) => ({ seconds: left, since, until: left })

  let first
  if (isNew) {
    const s = stretches[current]
    // A stopped copy can be older than our clock: play has gone on past its stop, as at a new delay.
    const isOn = s?.start <= now && (game.running || s.from <= game.seconds + 2)
    first = isOn ? { seconds: leftAt(s, now), since: now, until: s.to ?? floor }
      : stand(game.running && s?.start < Infinity ? s.from : game.seconds, now)
  } else {
    const leg = legAt(previous.clock, now), left = secondsLeft(previous, now)
    if (left > leg.until) {
      // Counting. A whistle it has run past, with nothing to say play went on from it: back there.
      const ahead = stops.filter(stop => stop < leg.seconds - 2), passed = ahead.filter(stop => stop >= left).pop()
      const goesOn = passed === undefined || stretches[stops.indexOf(passed)].start <= now
      first = goesOn ? { seconds: leg.seconds, since: leg.since,
        until: Math.min(left, ahead.find(stop => stop <= left) ?? floor) }
        : stand(passed - left <= 2 ? left : passed, now)
    } else first = stand(left, reach(leg))
  }

  const legs = [first]
  for (const s of stretches.slice(Math.max(0, current))) {
    // Each stands for 2 seconds at least before the next.
    const last = legs[legs.length - 1]
    let since = Math.max(s.start, reach(last) + 2000, now)
    if (since === Infinity) continue
    let left = leftAt(s, since)
    // It only goes back up from where no copy has had play yet. Otherwise it waits for play.
    if (left > last.until + 2 && last.until >= lowest - 2) {
      if (s.to >= last.until - 2) continue
      since = s.start + (s.from - last.until) * 1000
      left = last.until
    }
    const isOver = left === s.to
    // A second or two late, all of it is counted still. A second or two off where it stands stays.
    if (!isOver && s.from - left <= 2) left = s.from
    if (Math.abs(last.until - left) <= 2) left = last.until
    legs.push({ seconds: left, since, until: isOver ? left : Math.min(left, s.to ?? floor) })
  }
  return legs
}

// Whether a copy that's waiting can go up. It can once it's as old as the delay, and a goal or
// penalty as soon as our clock stands where it was: nothing in it is from later than that.
function isDue(next, shown, now) {
  if (next.taken <= now) return true
  if (!shown || next.id !== shown.id || now < reach(legAt(shown.clock ?? [ownClock(shown)], now))) return false
  // A game's own feed isn't left for the scores, which don't say who or when.
  const isGame = next.feed === "game"
  if (!isGame && shown.feed === "game") return false
  const scored = ["away", "home"].some(side => next[side].score > shown[side].score)
  // An overtime winner ends the game, so that copy can say it's over.
  const isWinner = scored && next.periodType === "OT" && isFinal(next.state)
  if (!isLive(shown.state) || !(isLive(next.state) || isWinner) || next.period !== shown.period) return false
  if (next.intermission || shown.intermission || next.periodType === "SO") return false
  if (!scored && !(isGame && shown.feed === "game" && next.events.length > shown.events.length)) return false
  // 2 seconds of slack, as for the stops.
  const least = secondsLeft(shown, now) - 2
  if (!isGame) return next.seconds >= least
  return next.events.every(e => e.period < next.period || periodLength(next) - secondsOf(e.time) >= least)
}

// Makes a new reading's situation fit our clock, which can be behind the copy it's from. A power
// play that ends a second or two off is the same one still: it ends when it did, and never goes up.
function fitSituation(previous, next, now) {
  const { kind, side, seconds } = next.situation ?? {}, ours = previous ? penaltyLeft(previous, now) : -1
  const left = secondsLeft(next, now)
  // Up early for a goal or penalty, the copy can have play we haven't got to: not its raised arm
  // or pulled goalie yet.
  if (previous && next.taken > now && next.seconds < left - 2 && (kind === "DP" || kind === "EN")) {
    next.situation = previous.situation?.kind === kind ? previous.situation : null
    return
  }
  if (!(seconds >= 0)) return
  // Behind the copy, it has had less of the power play, but none before the call. The scores
  // don't say when that was.
  const calls = (next.events ?? [])
    .filter(e => e.kind === "penalty" && e.period === next.period && e.team !== next[side].abbrev)
    .map(e => periodLength(next) - secondsOf(e.time))
  const behind = next.feed === "scores" ? 0 : Math.min(left, ...calls) - next.seconds
  next.situation.most = seconds + Math.max(0, behind)
  if (ours < 0 || previous.situation.side !== side) return
  const off = previous.seconds - previous.situation.seconds - (next.seconds - seconds)
  if (Math.abs(off) > 2) return
  next.situation.seconds = Math.max(0, seconds - off)
  next.situation.most = ours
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
