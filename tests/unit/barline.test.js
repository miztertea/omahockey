const test = require("node:test"), assert = require("node:assert/strict")
const { load, strings } = require("../load")
const BarLine = load("lib/BarLine.js"), Bricks = load("lib/Bricks.js"), Demo = load("lib/Demo.js")
const Settings = load("lib/Settings.js")

const now = new Date(2026, 11, 26, 13, 0).getTime()
// Logos as [CAR], and icons left out.
const say = pieces => pieces.map(({ logo, text }) => logo ? `[${logo}]` : text).filter(Boolean).join(" ")
const SEASON = { wins: 28, losses: 6, overtime: 3, rank: 1, points: 59, streak: "W4", lastTen: "8-2-0", goals: 48 }
const TABLE = [{ abbrev: "CAR", ...SEASON }]
const LAST = { away: "PIT", home: "CAR", awayScore: 2, homeScore: 8, extra: "" }
const about = (teams, others = 2) => ({ teams, now, others, table: TABLE, last: LAST, strings, locale: "en_US" })
const SOON = { away: "PIT", home: "CAR", start: now + 6 * 3600000, tbd: false, state: "FUT" }
const next = (line, game, teams = ["CAR"]) =>
  say(BarLine.pieces(line, game === null ? null : { ...SOON, ...game }, about(teams)))
// TOR 1, CAR 4, in the second.
const live = (line, name = "live", others = 2) => say(BarLine.pieces(line, Demo.game(name), about(["CAR"], others)))

test("between games", () => {
  assert.equal(next(["our.logo", "at", "their.logo", "bar", "day", "time"]), "[CAR] vs [PIT] | Today 7:00 PM")
  assert.equal(next(["puck", "countdown", "home.name", "away.name"]), "in 6h 0m Canes Penguins")
  assert.equal(next(["logo.BOS", "day", "time"], { tbd: true }), "[BOS] Today Time TBD")
  assert.equal(next(["our.logo", "at", "their.abbrev", "dot", "day"], null), "[CAR]", "nothing coming up")
})

test("vs or @, whichever way around they are", () => {
  assert.equal(next(["away.abbrev", "at", "home.abbrev"]), "PIT @ CAR")
  assert.equal(next(["home.abbrev", "at", "away.abbrev"]), "CAR vs PIT")
  assert.equal(next(["at", "their.abbrev"]), "vs PIT")
  assert.equal(next(["our.logo", "at", "their.abbrev"], { away: "CAR", home: "PIT" }), "[CAR] @ PIT")
  assert.equal(next(["at"], { away: "CAR", home: "PIT" }), "@")
})

test("ours is the top team's side, or the home one", () => {
  assert.equal(next(["our.abbrev"], {}, ["BOS", "PIT", "CAR"]), "PIT")
  assert.equal(next(["our.abbrev"], {}, []), "CAR")
})

test("during a game", () => {
  assert.equal(live(BarLine.FULL.barLive), "TOR 1–4 CAR · 2nd 8:46 +2")
  assert.equal(live(["our.logo", "our.score", "dash", "their.score", "their.logo"]), "[CAR] 4 – 1 [TOR]")
  assert.equal(live(["home.abbrev", "score", "away.abbrev"]), "CAR 4–1 TOR")
  assert.equal(live(["score", "at", "their.abbrev"]), "4–1 vs TOR", "our score first")
  assert.equal(live(["score"]), "4–1")
  assert.deepEqual(["int", "so", "final", "pregame"].map(name => name === "pregame"
    ? say(BarLine.pieces(BarLine.FULL.barLive, { ...Demo.game("live"), state: "PRE" }, about(["CAR"], 0)))
    : live(BarLine.FULL.barLive, name, 0)),
  ["TOR 1–4 CAR · 2nd INT", "TOR 4–4 CAR · SO", "TOR 2–4 CAR · Final", "TOR @ CAR · Pregame"])
})

test("the score is the way around the teams are named, whoever is followed", () => {
  const line = (...bricks) => ["CAR", "TOR", "BOS"].map(team =>
    say(BarLine.pieces(bricks, Demo.game("live"), about([team]))))
  // TOR 1, CAR 4: with nobody followed, ours is the home side.
  assert.deepEqual(line("our.abbrev", "at", "their.abbrev", "dot", "score"),
    ["CAR vs TOR · 4–1", "TOR @ CAR · 1–4", "CAR vs TOR · 4–1"])
  assert.deepEqual(line("away.abbrev", "at", "home.abbrev", "dot", "score"), Array(3).fill("TOR @ CAR · 1–4"))
  assert.deepEqual(line("score", "home.abbrev", "away.abbrev"), Array(3).fill("4–1 CAR TOR"))
  assert.deepEqual(line("away.abbrev", "score"), Array(3).fill("TOR 1–4"))
  assert.deepEqual(line("score", "at", "their.abbrev"), ["4–1 vs TOR", "1–4 @ CAR", "4–1 vs TOR"])
  assert.deepEqual(line("score"), ["4–1", "1–4", "1–4"])
})

test("before the game there's one vs or @, and only between the teams", () => {
  const pregame = (...bricks) => say(BarLine.pieces(bricks, { ...Demo.game("live"), state: "PRE" }, about(["CAR"], 0)))
  assert.equal(pregame("our.abbrev", "at", "their.abbrev", "dot", "period", "score"), "CAR vs TOR · Pregame")
  assert.equal(pregame("our.logo", "score", "at", "their.abbrev"), "[CAR] vs TOR")
  assert.equal(pregame("away.abbrev", "score", "home.abbrev"), "TOR @ CAR")
})

test("the season, the channel, the last one, and your own words", () => {
  const parts = ["record", "place", "points", "streak", "lastTen", "goals"].map(part => "our." + part)
  assert.equal(next([...parts, "their.record"]),
    "28-6-3 #1 Metro 59 PTS W4 8-2-0 +48")
  const tv = ["A", "B", "C"].map(network => ({ network, country: "US" }))
  assert.equal(next(["tv", "arena", "last", "text.Go. Canes"], { tv, arena: "Lenovo Center" }),
    "A, B Lenovo Center W 8–2 vs PIT Go. Canes")
})

test("shots, a power play and the latest goal", () => {
  assert.equal(live(["our.shots", "slash", "their.shots"]), "12 / 13")
  assert.match(live(["situation"], "pp"), /^CAR PP \d:\d\d$/)
  assert.equal(live(["situation"]), "")
  assert.match(live(["goal"]), /^\S+ 2nd \d+:\d\d$/)
})

test("a mark needs something on either side", () => {
  assert.equal(live(["dot", "period", "dot", "more", "bar"], "live", 0), "2nd")
  assert.equal(live(["period", "bar", "more", "bar", "clock"], "live", 0), "2nd | 8:46")
})

test("words next to each other are one piece, and little room leaves some out", () => {
  const line = ["our.logo", ...BarLine.FULL.barLive]
  const pieces = BarLine.joined(BarLine.pieces(line, Demo.game("live"), about(["CAR"])))
  assert.deepEqual(pieces.map(piece => piece.logo ?? piece.text), ["CAR", "TOR 1–4 CAR · 2nd 8:46 +2"])
  assert.equal(live(BarLine.brief(BarLine.FULL.barLive)), "TOR 1–4 CAR")
})

test("a line keeps what it knows, and older settings become one", () => {
  const read = (key, settings) => Settings.read({ teams: ["CAR"], ...settings })[key].join(" ")
  assert.equal(read("barNext", { barNext: ["puck", "nope", "logo.XYZ", "our.score", "logo.BOS", null, "constructor",
    "text.", "text.Hi!", "text." + "x".repeat(25)] }), "puck logo.BOS text.Hi!")
  assert.equal(read("barNext", { barNext: [] }), "", "empty is a choice too")
  assert.equal(read("barNext", { barNext: "next" }), "puck at their.abbrev dot day time")
  assert.equal(read("barNext", { teams: ["CAR", "BOS"], barIcon: "logo", barNextWhen: "countdown" }),
    "our.logo away.abbrev at home.abbrev dot countdown")
  assert.equal(read("barNext", { barIcon: "logo", barLogo: "SEA", barNextTeams: "off" }), "logo.SEA day time")
  assert.equal(read("barLive"), "puck away.abbrev score home.abbrev dot period clock more")
  assert.equal(read("barLive", { barIcon: "none", barLiveTeams: "opponent", barClock: false, barMore: false }),
    "score at their.abbrev")
})

test("bricks go in, move and come out", () => {
  const line = ["a", "b", "c"], put = (...how) => Bricks.put(line, ...how).join("")
  assert.deepEqual([put("x", -1, 0), put("x", -1, 3), put("x", -1, -1)], ["xabc", "abcx", "abc"])
  assert.deepEqual([put("a", 0, 3), put("c", 2, 0), put("b", 1, 1), put("b", 1, 2), put("b", 1, -1)],
    ["bca", "cab", "abc", "abc", "ac"])
  assert.equal(Bricks.put(Array(24).fill("dot"), "x", -1, 0).length, 24, "it can be too much")
})

test("the ready-made lines are all bricks", () => {
  for (const [line, ready] of Object.entries(Bricks.READY))
    for (const key of ready.flat()) assert.ok(Bricks.isBrick(key, line), key)
})
