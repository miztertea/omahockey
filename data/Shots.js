.pragma library
.import "Clean.js" as Clean
.import "Events.js" as Events

// Where on the ice things happened, and how many the goalies stopped, from
// the play-by-play.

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

// { away: [saves, shots against], home: [...] }.
function saves(plays, teams) {
  const faced = { away: [0, 0], home: [0, 0] }
  plays.forEach(play => {
    const isGoal = play.typeDescKey === "goal"
    if ((!isGoal && play.typeDescKey !== "shot-on-goal") || inShootout(play)) return
    const shooter = Events.sideOf(play.details?.eventOwnerTeamId, teams)
    // Nobody to stop one into an empty net.
    if (!shooter || !Clean.id(play.details.goalieInNetId)) return
    const line = faced[shooter === "home" ? "away" : "home"]
    line[1]++
    if (!isGoal) line[0]++
  })
  return faced
}
