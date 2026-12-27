.pragma library
.import "Clean.js" as Clean
.import "Events.js" as Events

// Where on the ice things happened, and how the goalies are doing, from the
// play-by-play.

const KINDS = { "goal": "goal", "shot-on-goal": "shot", "missed-shot": "miss", "hit": "hit" }
const MAX_MARKS = 600

const inShootout = play => play.periodDescriptor?.periodType === "SO"

// { kind, side, period, time, who, number, x, y, turned }, in feet from center
// ice. Teams change ends every period; here the home team always shoots at the
// right one, and turned is for when it really was the left.
function marks(plays, players, teams) {
  const found = []
  plays.forEach(play => {
    const kind = Object.prototype.hasOwnProperty.call(KINDS, play.typeDescKey) && KINDS[play.typeDescKey]
    const details = play.details || {}, side = Events.sideOf(details.eventOwnerTeamId, teams)
    const { xCoord, yCoord } = details, on = n => typeof n === "number" && Math.abs(n) <= 100
    if (!kind || !side || !on(xCoord) || !on(yCoord) || inShootout(play)) return
    const turned = play.homeTeamDefendingSide === "right", turn = turned ? -1 : 1
    const by = details.scoringPlayerId ?? details.shootingPlayerId ?? details.hittingPlayerId
    const { who, number } = players[Clean.id(by)] || { who: "", number: "" }
    const period = Clean.integer(play.periodDescriptor?.number, 20)
    const time = Clean.periodTime(play.timeInPeriod)
    found.push({ kind, side, period, time, who, number, x: turn * xCoord, y: turn * yCoord, turned })
  })
  return found.slice(-MAX_MARKS)
}

// { away: [{ who, saves, shots }], home: [...] }, in the order they came in.
function goalies(plays, players, teams) {
  const faced = { away: {}, home: {} }
  plays.forEach(play => {
    const isGoal = play.typeDescKey === "goal"
    if ((!isGoal && play.typeDescKey !== "shot-on-goal") || inShootout(play)) return
    const id = Clean.id(play.details?.goalieInNetId), shooter = Events.sideOf(play.details?.eventOwnerTeamId, teams)
    if (!players[id] || !shooter) return
    const own = faced[shooter === "home" ? "away" : "home"]
    const line = own[id] = own[id] || { who: players[id].who, saves: 0, shots: 0 }
    line.shots++
    if (!isGoal) line.saves++
  })
  return { away: Object.values(faced.away), home: Object.values(faced.home) }
}
