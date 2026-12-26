const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Teams = load("data/Teams.js"), Standings = load("data/Standings.js"), Playoffs = load("data/Playoffs.js")
const spring = load("lib/Demo.js").playoffs()

const names = (bracket, letters) => letters.split("")
  .map(letter => bracket.series[letter].map(side => side.abbrev || `(${side.seed})`).join(" "))
const locked = bracket => Playoffs.LETTERS.flatMap(letter => bracket.series[letter])
  .filter(side => side.locked).map(side => side.abbrev)
const firstRound = Object.fromEntries("ABCDEFGH".split("")
  .map(letter => [letter, spring.series[letter].map(team => ({ ...team, wins: 0 }))]))

test("standings: records, and who has clinched", () => {
  const { records, clinched, year } = Standings.parse(JSON.stringify({ standings: [
    { seasonId: 20262027, teamAbbrev: { default: "CAR" }, wins: 22, losses: 4, otLosses: 3, clinchIndicator: "z" },
    { seasonId: 20262027, teamAbbrev: { default: "NYR" }, wins: "<b>", losses: 12, otLosses: 2, clinchIndicator: "e" },
    { teamAbbrev: { default: "<img src=x>" }, wins: 1, losses: 1, otLosses: 1, clinchIndicator: "x" },
    null, {}
  ] }))
  assert.deepEqual([records, clinched, year], [{ CAR: "22-4-3", NYR: "0-12-2" }, ["CAR"], 2027])
  assert.equal(Standings.parse("nope"), null)
})

test("the season is over once sixteen are in and everybody has played as many", () => {
  const table = gamesPlayed => JSON.stringify({ standings: Teams.TEAMS.map(({ abbrev }, i) => ({
    seasonId: 20262027, teamAbbrev: { default: abbrev }, gamesPlayed: gamesPlayed(i),
    clinchIndicator: spring.clinched.includes(abbrev) ? "x" : "e"
  })) })
  assert.equal(Standings.parse(table(() => 82)).over, true)
  assert.equal(Standings.parse(table(i => i ? 82 : 81)).over, false)
})

test("the league's bracket", () => {
  const side = (key, { abbrev, seed, wins }) => ({
    [key + "SeedTeam"]: { abbrev }, [key + "SeedWins"]: wins,
    [key + "SeedRankAbbrev"]: seed.startsWith("WC") ? seed : "D" + seed[1]
  })
  const series = Object.entries(spring.series).map(([seriesLetter, [top, bottom]]) =>
    ({ seriesLetter, ...side("top", top), ...side("bottom", bottom) }))
  assert.deepEqual(Playoffs.parse(JSON.stringify({ series: [...series, { seriesLetter: "Z" }, null] })), spring.series)
  assert.deepEqual(Playoffs.parse('{"series":[{"seriesLetter":"I"}]}').I[0], { abbrev: "", seed: "", wins: 0 })
  assert.equal(Playoffs.parse("<html>"), null)
})

test("finished: everybody in place, and a champion", () => {
  const bracket = Playoffs.bracket(spring)
  assert.deepEqual([bracket.state, bracket.champion], ["set", "CAR"])
  assert.deepEqual(names(bracket, "KLNJIMO"),
    ["COL MIN", "VGK ANA", "COL VGK", "CAR PHI", "BUF MTL", "CAR MTL", "VGK CAR"])
  const [west, east] = bracket.series.O
  assert.deepEqual([west.wins, west.lost, east.wins, east.won], [2, true, 4, true])
})

test("nobody has clinched: all of it is projected", () => {
  const bracket = Playoffs.bracket({ year: 2027, clinched: [], over: false, series: firstRound })
  assert.deepEqual([bracket.state, bracket.champion, locked(bracket)], ["projected", "", []])
  assert.deepEqual(names(bracket, "ACIO"), ["BUF BOS", "CAR OTT", "() ()", "() ()"])
})

test("some have: they're locked among the projected", () => {
  const bracket = Playoffs.bracket({ year: 2027, clinched: ["CAR", "PHI"], over: false, series: firstRound })
  assert.deepEqual([bracket.state, locked(bracket)], ["filling", ["CAR", "PHI"]])
  assert.ok(!bracket.series.C[0].playing)
})

test("no matchups at all: the seeds", () => {
  const bracket = Playoffs.bracket({ year: 2028, clinched: [], over: false, series: {} })
  assert.equal(bracket.state, "empty")
  assert.deepEqual(names(bracket, "ABCHO"), ["(A1) (WC)", "(A2) (A3)", "(M1) (WC)", "(P2) (P3)", "() ()"])
  assert.equal(Playoffs.bracket(null).state, "empty")
})

test("set, then under way whatever the standings say", () => {
  const set = Playoffs.bracket({ year: 2027, clinched: spring.clinched, over: true, series: firstRound })
  assert.deepEqual([set.state, locked(set).length, ...names(set, "I")], ["set", 16, "() ()"])
  assert.ok(set.series.A[0].playing && !set.series.A[0].won)

  const series = { ...firstRound, C: spring.series.C }
  const underWay = Playoffs.bracket({ year: 2027, clinched: [], over: false, series })
  assert.deepEqual([underWay.state, ...names(underWay, "J")], ["set", "CAR ()"])
  assert.ok(!underWay.series.J[0].playing, "no opponent yet")
})

test("from the cache, checked like anything else", () => {
  assert.deepEqual(Playoffs.clean(spring), spring)
  assert.equal(Playoffs.clean(null), null)
  assert.equal(Playoffs.clean({ year: "soon" }), null)
  const nobody = { abbrev: "", seed: "", wins: 0 }
  const raw = { year: 2027, clinched: ["<b>", "CAR"], series: { A: [{ abbrev: "<i>", wins: 9 }, null], Q: 1 } }
  assert.deepEqual(Playoffs.clean(raw), { year: 2027, over: false, clinched: ["CAR"], series: { A: [nobody, nobody] } })
})
