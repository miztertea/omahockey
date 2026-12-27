const test = require("node:test"), assert = require("node:assert/strict")
const fs = require("node:fs"), path = require("node:path")
const { load, root } = require("../load")
const Springs = load("data/Springs.js"), Bracket = load("data/Bracket.js")

const file = JSON.parse(fs.readFileSync(path.join(root, "data/springs.json"), "utf8"))
const springs = Springs.years(file).map(year => Springs.unpack(file, year))
const json = JSON.stringify

test("every spring but the one that was locked out", () => {
  const years = springs.map(({ year }) => year)
  const all = Array.from({ length: years.at(-1) - Springs.FIRST + 1 }, (_, i) => Springs.FIRST + i)
  assert.deepEqual(years, all.filter(year => year !== 2005))
  assert.equal(Springs.unpack(file, 2005), null)
  assert.deepEqual(JSON.parse(json(Springs.pack(springs))), file)
})

test("who won them, but for the flu of 1919", () => {
  const winners = Springs.champions(file)
  for (const spring of springs) assert.deepEqual(winners[spring.year] ?? null, Springs.champion(spring))
  assert.deepEqual(springs.filter(spring => !Springs.champion(spring)).map(({ year }) => year), [1919])
  assert.equal(winners[2006].abbrev, "CAR")
  assert.deepEqual(Springs.unpack(file, 2006).clincher,
    { name: "Frantisek Kaberle", team: "CAR", period: 2, time: "04:18" })
})

test("any format has a place for each series, and nobody's on top of another", () => {
  for (const { year, series } of springs) {
    const { places, final, left, right } = Bracket.layout(series, Bracket.feeders(series))
    assert.equal(Object.keys(places).length, series.length, `${year}`)
    assert.equal(new Set(Object.values(places).map(json)).size, series.length, `${year}`)
    assert.deepEqual(places[final], { column: 0, y: 0.5 })
    assert.ok(Object.values(places).every(({ column, y }) => column >= -left && column <= right && y > 0 && y < 1))
  }
})

test("game by game, from nothing to a champion", () => {
  for (const spring of springs) {
    const games = Bracket.inOrder(spring), final = Springs.finalOf(spring).letter
    const before = Bracket.after(spring, games, 0), end = Bracket.after(spring, games, games.length)
    assert.ok(Object.values(before).every(({ sides }) => sides.every(({ wins, won }) => wins === 0 && !won)))
    for (const { letter, won } of spring.series) {
      assert.equal(end[letter].sides.findIndex(side => side.won), won, `${spring.year} ${letter}`)
      assert.ok(end[letter].sides.every(({ team }) => team), `${spring.year} ${letter}`)
    }
    // Nobody has it before the last game.
    const almost = Bracket.after(spring, games, games.length - 1)[final]
    assert.ok(!almost.sides.some(({ won }) => won), `${spring.year}`)
  }
})

test("who scored", () => {
  const goal = (first, last, team, awayScore, homeScore, assists = []) => ({
    firstName: { default: first }, lastName: { default: last }, teamAbbrev: { default: team },
    timeInPeriod: "04:18", awayScore, homeScore, assists
  })
  const kaberle = goal("Frantisek", "Kaberle", "CAR", 0, 2, [goal("Cory", "Stillman", "CAR")])
  const text = json({ summary: { scoring: [{ periodDescriptor: { number: 2 }, goals: [kaberle, null] }] } })
  assert.deepEqual(Springs.readGoals(text), [{
    name: "Frantisek Kaberle", team: "CAR", period: 2, time: "04:18", assists: ["Cory Stillman"], photo: "",
    score: [0, 2]
  }])
  assert.deepEqual(Springs.readGoals("{}"), [])
  assert.equal(Springs.readGoals("<html>"), null)
})

test("nothing usable from the league", () => {
  const colors = () => ({ primary: "#000000", accent: "#FFFFFF" })
  for (const bracket of ["", "<html>", "{}", '{"series":[null,{}]}']) {
    assert.equal(Springs.parse(2027, colors, bracket, []), null)
  }
  const holes = json({ summary: { scoring: [null] }, awayTeam: { score: 1 }, homeTeam: { score: 0 } })
  assert.deepEqual(Springs.readGoals(holes), [])
})
