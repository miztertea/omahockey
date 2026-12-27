.pragma library
.import "Clean.js" as Clean

// The goals and penalties in a game, from its play-by-play:
//   { period, periodType, maxRegulation, time, kind, team, player, who, number, photo, what, mins, major }
// kind is "goal" or "penalty", player the league's number for whoever it was,
// who their last name, and what the rulebook's name for it. A goal also has
// { first, total, assists }: the rest of the scorer's name, their goals this
// season, and who set it up, as { player, who, photo }.

const MAX_EVENTS = 150

// Penalties that put a team a man down; misconducts don't. Fights count too,
// even though they usually offset.
const SHORTHANDED = ["MIN", "MAJ", "BEN", "MAT"]

const GOALS = {
  even: "Goal", powerPlay: "Power-Play Goal", shortHanded: "Short-Handed Goal", emptyNet: "Empty-Net Goal"
}

// The feed's names for penalties that don't simply read as the rulebook's.
const INFRACTIONS = {
  "broken-stick": "Playing with a Broken Stick",
  "butt-ending": "Butt-Ending",
  "cross-checking": "Cross-Checking",
  "delaying-game": "Delay of Game",
  "delaying-game-equipment": "Delay of Game",
  "delaying-game-face-off-violation": "Delay of Game",
  "delaying-game-puck-over-glass": "Delay of Game",
  "delaying-game-smothering-puck": "Delay of Game",
  "delaying-game-unsuccessful-challenge": "Delay of Game",
  "goalkeeper-displaced-net": "Delay of Game",
  "head-butting": "Head-Butting",
  "high-sticking": "High-Sticking",
  "illegal-check-to-head": "Illegal Check to the Head",
  "instigator": "Instigating",
  "interference-goalkeeper": "Goaltender Interference",
  "leaving-penalty-box": "Leaving the Penalty Box",
  "puck-thrown-forward-goalkeeper": "Delay of Game",
  "roughing-removing-opponents-helmet": "Roughing"
}

const SMALL_WORDS = ["a", "an", "and", "for", "from", "of", "on", "the", "to", "with"]

function titleCase(phrase) {
  return phrase.split(" ")
    .map((word, i) => i > 0 && SMALL_WORDS.includes(word) ? word : word.charAt(0).toUpperCase() + word.slice(1))
    .join(" ")
}

// "holding-the-stick" -> "Holding the Stick".
function infraction(key) {
  const k = Clean.text(key, 60).toLowerCase().replace(/-double-minor$/, "")
  if (/^fighting/.test(k)) return "Fighting"
  return INFRACTIONS[k] || titleCase(k.replace(/-/g, " "))
}

// A situation code is four digits: the away goalie, away skaters, home
// skaters and home goalie on the ice. null for anything else, such as the
// ones for shootout attempts.
function onIce(code) {
  const digits = /^([01])([3-6])([3-6])([01])$/.exec(String(code || ""))
  if (!digits) return null
  const [awayGoalie, away, home, homeGoalie] = digits.slice(1).map(Number)
  return { away: { goalie: awayGoalie, skaters: away }, home: { goalie: homeGoalie, skaters: home } }
}

// The code on a goal is the situation it was scored in.
function goalName(code, side) {
  const ice = onIce(code)
  if (!ice) return GOALS.even
  const us = ice[side], them = ice[side === "home" ? "away" : "home"]
  if (!them.goalie) return GOALS.emptyNet
  return us.skaters > them.skaters ? GOALS.powerPlay : us.skaters < them.skaters ? GOALS.shortHanded : GOALS.even
}

function sweater(value) {
  const n = Number(value)
  return isFinite(n) && n >= 0 && n < 100 ? String(Math.floor(n)) : ""
}

function rosterOf(spots) {
  const players = {}
  Clean.list(spots, 120).forEach(spot => {
    const id = Clean.id(spot && spot.playerId)
    if (!id) return
    players[id] = {
      player: id,
      who: Clean.name(spot.lastName), first: Clean.name(spot.firstName), number: sweater(spot.sweaterNumber),
      photo: Clean.photo(spot.headshot)
    }
  })
  return players
}

function penalty(details, player) {
  const type = String(details.typeCode || "")
  if (!SHORTHANDED.includes(type)) return null
  return Object.assign({
    kind: "penalty",
    what: infraction(details.descKey),
    mins: Clean.integer(details.duration, 10),
    major: type === "MAJ" || type === "MAT"
    // A bench minor goes against the bench, not a player.
  }, type === "BEN" ? { player: "", who: "Bench", number: "", photo: "" } : player)
}

// Equal time to both sides at the same moment is no power play, so it isn't
// listed. Fights are, either way.
function dropOffsetting(events) {
  const minutes = {}
  const moment = e => e.period + "/" + e.time
  const counts = e => e.kind === "penalty" && e.what !== "Fighting"
  events.filter(counts).forEach(e => {
    const teams = minutes[moment(e)] = minutes[moment(e)] || {}
    teams[e.team] = (teams[e.team] || 0) + e.mins
  })
  return events.filter(e => {
    if (!counts(e)) return true
    const totals = Object.values(minutes[moment(e)])
    return totals.length !== 2 || totals[0] !== totals[1]
  })
}

function secondsInto(time) {
  const [minutes, seconds] = time.split(":").map(Number)
  return minutes * 60 + seconds
}

function goal(details, what, players, team) {
  const scorer = players[Clean.id(details.scoringPlayerId)] 
    || { player: "", who: team, first: "", number: "", photo: "" }
  const assists = [details.assist1PlayerId, details.assist2PlayerId]
    .map(id => players[Clean.id(id)]).filter(Boolean)
    .map(({ player, who, photo }) => ({ player, who, photo }))
  return Object.assign({
    kind: "goal", what, mins: 0, major: false, assists, total: Clean.integer(details.scoringPlayerTotal, 200)
  }, scorer)
}

// teams: { away: { id, abbrev }, home: { id, abbrev } }, players: see rosterOf.
function fromPlays(plays, players, teams, maxRegulation) {
  const events = []
  plays.forEach(play => {
    if (!play || (play.typeDescKey !== "goal" && play.typeDescKey !== "penalty")) return
    const details = play.details || {}, descriptor = play.periodDescriptor || {}
    const side = sideOf(details.eventOwnerTeamId, teams)
    const time = Clean.periodTime(play.timeInPeriod), periodType = Clean.periodType(descriptor.periodType)
    if (!side || !time) return

    const team = teams[side].abbrev
    let event = null
    if (play.typeDescKey === "penalty") {
      const { player, who, number, photo } = players[Clean.id(details.committedByPlayerId)]
        || { player: "", who: team, number: "", photo: "" }
      event = penalty(details, { player, who, number, photo })
    }
    // A shootout's goals are kept apart: see Game.js.
    else if (periodType !== "SO") event = goal(details, goalName(play.situationCode, side), players, team)
    if (event) events.push(Object.assign(event, {
      team, time, periodType, maxRegulation, period: Clean.integer(descriptor.number, 20)
    }))
  })
  return dropOffsetting(events)
    .sort((a, b) => a.period - b.period || secondsInto(a.time) - secondsInto(b.time))
    .slice(-MAX_EVENTS)
}

function sideOf(teamId, teams) {
  if (teamId === undefined || teamId === null) return ""
  return ["away", "home"].find(side => String(teams[side].id) === String(teamId)) || ""
}
