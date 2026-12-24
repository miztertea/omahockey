// node tests/playoffs.test.js
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const load = (file, globals) => {
  const src = fs.readFileSync(path.join(__dirname, "..", file), "utf8").replace(/^\.(pragma|import).*$/gm, "")
  const c = Object.assign({}, globals); vm.createContext(c); vm.runInContext(src, c); return c
}
const M = load("Model.js"), L = load("League.js", { Model: M }), P = load("Playoffs.js", { Model: M, League: L })
const eq = (a, b) => assert.deepEqual(JSON.parse(JSON.stringify(a)), b)
const names = (b, l) => b.series[l].map(t => t.abbrev || "(" + t.seed + ")").join(" ")
const LETTERS = "ABCDEFGHIJKLMNO".split("")

// Standings
const rows = (marks, played = () => 82) => JSON.stringify({ standings: L.TEAMS.map((t, i) => ({ seasonId: 20262027,
  teamAbbrev: { default: t.abbrev }, gamesPlayed: played(i), clinchIndicator: marks[t.abbrev] })) })
eq(P.parseStandings(rows({})), { year: 2027, clinched: [], over: false })
eq(P.parseStandings(rows({ CAR: "z", BOS: "x", TOR: "e", EDM: "<b>" })), { year: 2027, clinched: ["BOS", "CAR"], over: false })
const demo = P.demo(), full = Object.fromEntries(demo.clinched.map(a => [a, "x"]))
assert.equal(demo.clinched.length, 16)
assert.equal(P.parseStandings(rows(full)).over, true)
assert.equal(P.parseStandings(rows(full, i => i ? 82 : 81)).over, false, "a game still to play")
assert.equal(P.parseStandings("{"), null); assert.equal(P.parseStandings('{"standings":[null,{}]}'), null)

// The feed's shape, from the demo's data
const feed = d => JSON.stringify({ series: LETTERS.filter(l => d.series[l]).map(l => {
  const side = (k, t) => ({ [k + "SeedTeam"]: { abbrev: t.abbrev }, [k + "SeedRankAbbrev"]: /^WC/.test(t.seed) ? t.seed : "D" + t.seed[1], [k + "SeedWins"]: t.wins })
  return Object.assign({ seriesLetter: l }, side("top", d.series[l][0]), side("bottom", d.series[l][1]))
}).concat([{ seriesLetter: "Z" }, null]) })
eq(P.parseBracket(feed(demo)), JSON.parse(JSON.stringify(demo.series)))
eq(P.parseBracket('{"series":[{"seriesLetter":"I"}]}').I[0], { abbrev: "", seed: "", wins: 0 })
assert.equal(P.parseBracket("<html>"), null)

// Finished: everybody in place, west on top in the final
let b = P.bracket(demo)
assert.equal(b.state, "set"); assert.equal(b.champion, "CAR")
eq(["K", "L", "N", "J", "I", "M", "O"].map(l => names(b, l)), ["COL MIN", "VGK ANA", "COL VGK", "CAR PHI", "BUF MTL", "CAR MTL", "VGK CAR"])
eq(b.series.O.map(t => t.wins), [2, 4]); assert.ok(b.series.O[0].lost && b.series.O[1].won)

// Nobody has clinched: all projected
const zeroed = Object.fromEntries("ABCDEFGH".split("").map(l => [l, demo.series[l].map(t => Object.assign({}, t, { wins: 0 }))]))
const locked = b => LETTERS.flatMap(l => b.series[l]).filter(t => t.locked).map(t => t.abbrev)
b = P.bracket({ year: 2027, clinched: [], over: false, series: zeroed })
assert.equal(b.state, "projected"); assert.equal(b.champion, ""); eq(locked(b), [])
eq(["A", "C", "I", "O"].map(l => names(b, l)), ["BUF BOS", "CAR OTT", "() ()", "() ()"])
// Some have: locked where they stand, among the projected
b = P.bracket({ year: 2027, clinched: ["CAR", "PHI"], over: false, series: zeroed })
assert.equal(b.state, "filling"); eq(locked(b), ["CAR", "PHI"]); assert.ok(!b.series.C[0].on)
// No matchups at all: just the seeds
b = P.bracket({ year: 2028, clinched: [], over: false, series: {} })
assert.equal(b.state, "empty")
eq(["A", "B", "C", "H", "O"].map(l => names(b, l)), ["(A1) (WC)", "(A2) (A3)", "(M1) (WC)", "(P2) (P3)", "() ()"])
// Set, not begun; then under way, whatever the standings say
b = P.bracket({ year: 2027, clinched: demo.clinched, over: true, series: zeroed })
assert.equal(b.state, "set"); assert.equal(locked(b).length, 16); assert.ok(b.series.A[0].on && !b.series.A[0].won); assert.equal(names(b, "I"), "() ()")
const begun = Object.assign({}, zeroed, { C: demo.series.C })
b = P.bracket({ year: 2027, clinched: [], over: false, series: begun })
assert.equal(b.state, "set"); assert.equal(names(b, "J"), "CAR ()"); assert.ok(!b.series.J[0].on)
assert.equal(P.bracket(null).state, "empty")

// Cache
eq(P.clean(JSON.parse(JSON.stringify(demo))), JSON.parse(JSON.stringify(demo)))
assert.equal(P.clean(null), null); assert.equal(P.clean({ year: "2027" }), null)
eq(P.clean({ year: 2027, clinched: ["<b>", "CAR"], series: { A: [{ abbrev: "<i>", wins: 9 }, null], Q: 1 } }),
  { year: 2027, over: false, clinched: ["CAR"], series: { A: [{ abbrev: "", seed: "", wins: 0 }, { abbrev: "", seed: "", wins: 0 }] } })
console.log("playoffs ok")
