.pragma library
.import "Clean.js" as Clean
.import "Events.js" as Events

// A game as it's called, newest first:
//   { id, kind, team, who, other, what, more, mins, major, assists, score,
//     period, periodType, maxRegulation, time }
// kind is the league's name for it, who did it to or with other, and what is a
// goal's kind or a penalty's name, as in Events.js, or one of the short ones below.
// Format.play has the words for it.

// Who's in each. Turnovers are left out, as there are too many of them, and what
// isn't here isn't shown.
const PLAYERS = {
  "faceoff": ["winningPlayerId", "losingPlayerId"],
  "shot-on-goal": ["shootingPlayerId", "goalieInNetId"],
  "missed-shot": ["shootingPlayerId"],
  "blocked-shot": ["blockingPlayerId", "shootingPlayerId"],
  "hit": ["hittingPlayerId", "hitteePlayerId"],
  "goal": ["scoringPlayerId"],
  "penalty": ["committedByPlayerId"],
  "stoppage": [], "period-start": [], "period-end": [], "game-end": []
}

const MISSES = { wide: /wide/, over: /^above/, post: /post$/, crossbar: /^hit-crossbar$/ }
const STOPS = {
  icing: /^icing$/, offside: /^offside$/, handPass: /^hand-pass$/, highStick: /^high-stick$/,
  out: /^puck-in-/, frozen: /puck-frozen/, tv: /^tv-/, timeout: /timeout$/, review: /^(chlg|video)-/,
  injury: /injury$/, saved: /^goalie-stopped/
}
function named(reason, names) { return Object.keys(names).find(name => names[name].test(String(reason))) ?? "" }
function missed(reason) { return named(reason, MISSES) }

// teams and players as for Events.fromPlays.
function called(plays, players, teams, maxRegulation) {
  return plays.filter(play => Array.isArray(PLAYERS[play.typeDescKey]))
    .sort((a, b) => b.sortOrder - a.sortOrder)
    .map(play => read(play, players, teams, maxRegulation))
    .filter(Boolean)
}

function read(play, players, teams, maxRegulation) {
  const kind = play.typeDescKey, details = play.details || {}, descriptor = play.periodDescriptor || {}
  const id = Clean.integer(play.eventId, 1e9), time = Clean.periodTime(play.timeInPeriod)
  const [who, other] = PLAYERS[kind].map(key => players[Clean.id(details[key])]?.who ?? "")
  const owner = Events.sideOf(details.eventOwnerTeamId, teams), periodType = Clean.periodType(descriptor.periodType)
  if (!id || !time || PLAYERS[kind].length && !owner) return null

  // A blocked shot is the shooter's, and it's the other team's block unless a
  // teammate was in the way.
  const blocked = kind === "blocked-shot" && details.reason !== "teammate-blocked"
  const side = !blocked ? owner : owner === "away" ? "home" : "away"
  let what = "", more = ""
  if (kind === "goal") what = Events.goalKind(play.situationCode, side)
  if (kind === "penalty") what = Events.infraction(details.descKey)
  if (kind === "missed-shot") what = missed(details.reason)
  if (kind === "stoppage") {
    [what, more] = [details.reason, details.secondaryReason].map(reason => named(reason, STOPS))
    // The save has just been called.
    if (what === "saved") [what, more] = [more, ""]
    if (!what && named(details.reason, STOPS)) return null
    if (more === what) more = ""
  }
  return {
    id, kind, what, more, who: who ?? "", other: other ?? "", team: teams[side]?.abbrev ?? "",
    mins: Clean.integer(details.duration, 10), major: ["MAJ", "MAT"].includes(details.typeCode),
    assists: [details.assist1PlayerId, details.assist2PlayerId].map(key => players[Clean.id(key)]?.who).filter(Boolean),
    // In a shootout it doesn't change.
    score: kind !== "goal" || periodType === "SO" ? null : {
      away: { abbrev: teams.away.abbrev, score: Clean.integer(details.awayScore, 99) },
      home: { abbrev: teams.home.abbrev, score: Clean.integer(details.homeScore, 99) }
    },
    period: Clean.integer(descriptor.number, 20), periodType, maxRegulation, time
  }
}
