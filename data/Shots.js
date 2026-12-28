.pragma library
.import "Clean.js" as Clean
.import "Events.js" as Events
.import "Plays.js" as Plays

// Where on the ice things happened, and who has been in the middle of it, from
// the play-by-play.

const KINDS = { "goal": "goal", "shot-on-goal": "shot", "missed-shot": "miss", "hit": "hit" }
const MAX_MARKS = 600
const TYPES = ["wrist", "snap", "slap", "backhand", "tip-in", "deflected", "wrap-around", "poke", "bat", "between-legs"]
const GOAL_LINE = 89                    // from center ice
const CLOSE = 20

const inShootout = play => play.periodDescriptor?.periodType === "SO"

// { kind, side, period, time, player, who, number, x, y, turned, type, miss, feet },
// in feet from center ice. Teams change ends every period; here the home team
// always shoots at the right one, and turned is for when it really was the left.
// type is one of TYPES or "", miss how it did, and feet how far from the net.
function marks(plays, players, teams) {
  const found = []
  plays.forEach(play => {
    const kind = Object.prototype.hasOwnProperty.call(KINDS, play.typeDescKey) && KINDS[play.typeDescKey]
    const details = play.details || {}, side = Events.sideOf(details.eventOwnerTeamId, teams)
    const { xCoord, yCoord } = details, on = n => typeof n === "number" && Math.abs(n) <= 100
    if (!kind || !side || !on(xCoord) || !on(yCoord) || inShootout(play)) return
    const turned = play.homeTeamDefendingSide === "right", turn = turned ? -1 : 1
    const by = details.scoringPlayerId ?? details.shootingPlayerId ?? details.hittingPlayerId
    const { player, who, number } = players[Clean.id(by)] || { player: "", who: "", number: "" }
    const period = Clean.integer(play.periodDescriptor?.number, 20)
    const time = Clean.periodTime(play.timeInPeriod)
    const x = turn * xCoord, y = turn * yCoord
    found.push({
      kind, side, period, time, player, who, number, x, y, turned,
      type: TYPES.includes(details.shotType) ? details.shotType : "",
      miss: kind === "miss" ? Plays.missed(details.reason) : "",
      feet: Math.round(Math.hypot(x - (side === "home" ? GOAL_LINE : -GOAL_LINE), y))
    })
  })
  return found.slice(-MAX_MARKS)
}

// How a team has been shooting, in some of those: { tries, onNet, close, feet },
// with feet on average, or -1 without any.
function shooting(marks, side) {
  const tries = marks.filter(mark => mark.side === side && mark.kind !== "hit")
  return {
    tries: tries.length,
    onNet: tries.filter(({ kind }) => kind !== "miss").length,
    close: tries.filter(({ feet }) => feet <= CLOSE).length,
    feet: tries.length ? tries.reduce((sum, { feet }) => sum + feet, 0) / tries.length : -1
  }
}

// Each team's goalies, in the order they came in:
// { away: [{ player, who, photo, saves, shots }], home: [...] }.
function goalies(plays, players, teams) {
  const faced = { away: [], home: [] }
  plays.forEach(play => {
    const isGoal = play.typeDescKey === "goal"
    if ((!isGoal && play.typeDescKey !== "shot-on-goal") || inShootout(play)) return
    const shooter = Events.sideOf(play.details?.eventOwnerTeamId, teams)
    // Nobody to stop one into an empty net.
    const id = Clean.id(play.details?.goalieInNetId), goalie = players[id]
    if (!shooter || !goalie) return
    const own = faced[shooter === "home" ? "away" : "home"]
    let line = own.find(line => line.player === id)
    if (!line) own.push(line = { player: id, who: goalie.who, photo: goalie.photo, saves: 0, shots: 0 })
    line.shots++
    if (!isGoal) line.saves++
  })
  return faced
}

// The skater with the most points for each team, then goals, then shots:
// { away: { player, who, photo, goals, assists, shots }, home }, or null without any.
function best(plays, players, teams) {
  const lines = { away: {}, home: {} }
  const count = (side, rawId, what) => {
    const id = Clean.id(rawId), player = players[id]
    if (!player) return
    const { who, photo } = player
    const line = lines[side][id] = lines[side][id]
      || { player: id, who, photo, goals: 0, assists: 0, shots: 0 }
    line[what]++
  }
  plays.forEach(play => {
    const details = play.details || {}, side = Events.sideOf(details.eventOwnerTeamId, teams)
    if (!side || inShootout(play)) return
    if (play.typeDescKey === "shot-on-goal") count(side, details.shootingPlayerId, "shots")
    if (play.typeDescKey !== "goal") return
    count(side, details.scoringPlayerId, "goals")
    count(side, details.scoringPlayerId, "shots")
    count(side, details.assist1PlayerId, "assists")
    count(side, details.assist2PlayerId, "assists")
  })
  const worth = ({ goals, assists, shots }) => (goals + assists) * 10000 + goals * 100 + shots
  const top = side => Object.values(lines[side]).sort((a, b) => worth(b) - worth(a))[0] ?? null
  return { away: top("away"), home: top("home") }
}
