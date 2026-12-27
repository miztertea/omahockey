const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Teams = load("data/Teams.js"), Standings = load("data/Standings.js")
const spring = load("tests/spring.js").playoffs()

const row = (abbrev, more) => ({ seasonId: 20262027, teamAbbrev: { default: abbrev }, ...more })
const parse = standings => Standings.parse(JSON.stringify({ standings }))

test("a team's numbers", () => {
  const { teams, year } = parse([row("CAR", {
    divisionSequence: 1, gamesPlayed: 36, wins: 27, losses: 6, otLosses: 3, points: 57, goalDifferential: 41,
    l10Wins: 7, l10Losses: 2, l10OtLosses: 1, streakCode: "W", streakCount: 3, clinchIndicator: "z"
  })])
  assert.equal(year, 2027)
  assert.deepEqual(teams, [{
    abbrev: "CAR", rank: 1, played: 36, wins: 27, losses: 6, overtime: 3, points: 57, goals: 41,
    lastTen: "7-2-1", streak: "W3", clinched: true
  }])
  assert.deepEqual(Standings.records(teams), { CAR: "27-6-3" })
})

test("the best of a division first, and no nonsense", () => {
  const { teams, clinched } = parse([
    row("NYR", { divisionSequence: 8, wins: "<b>", goalDifferential: -30, streakCode: "<i>", clinchIndicator: "e" }),
    row("CAR", { divisionSequence: 1, clinchIndicator: "x" }),
    row("<img src=x>", { clinchIndicator: "x" }), null, {}
  ])
  assert.deepEqual(teams.map(({ abbrev, wins, goals, streak }) => [abbrev, wins, goals, streak]),
    [["CAR", 0, 0, ""], ["NYR", 0, -30, ""]])
  assert.deepEqual(clinched, ["CAR"])
  assert.equal(Standings.parse("nope"), null)
})

test("the season is over once sixteen are in and everybody has played as many", () => {
  const table = gamesPlayed => Teams.TEAMS.map(({ abbrev }, i) => ({
    seasonId: 20262027, teamAbbrev: { default: abbrev }, gamesPlayed: gamesPlayed(i),
    clinchIndicator: spring.clinched.includes(abbrev) ? "x" : "e"
  }))
  assert.equal(parse(table(() => 82)).over, true)
  assert.equal(parse(table(i => i ? 82 : 81)).over, false)
})
