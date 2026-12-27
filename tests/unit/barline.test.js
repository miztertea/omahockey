const test = require("node:test"), assert = require("node:assert/strict")
const { load, strings } = require("../load")
const BarLine = load("lib/BarLine.js"), Demo = load("lib/Demo.js"), Settings = load("lib/Settings.js")

const now = new Date(2026, 11, 26, 13, 0).getTime()
const config = more => Settings.read({ teams: ["CAR"], ...more })
// TOR 1, CAR 4, in the second.
const live = (more, name = "live", others = 2) =>
  BarLine.join(BarLine.live(Demo.game(name), config(more), others, strings))
const next = (more, game) => BarLine.join(BarLine.next(
  { away: "PIT", home: "CAR", start: now + 6 * 3600000, tbd: true, ...game }, config(more), now, strings, "en_US"))

test("between games", () => {
  assert.equal(next(), "vs PIT · Today Time TBD")
  assert.equal(next({}, { away: "CAR", home: "PIT" }), "@ PIT · Today Time TBD")
  assert.equal(next({ barNextTeams: "both", barNextWhen: "countdown" }, { tbd: false }), "PIT @ CAR · in 6h 0m")
  assert.equal(next({ barNextTeams: "off", barNextWhen: "countdown" }, { tbd: false }), "in 6h 0m")
  assert.equal(next({ barNextWhen: "off" }), "vs PIT")
  assert.equal(next({ barNextTeams: "off", barNextWhen: "off" }), "")
})

test("when both teams are followed, both are named", () => {
  assert.equal(next({ teams: ["CAR", "PIT"], barNextTeams: "opponent", barNextWhen: "off" }), "PIT @ CAR")
})

test("during a game", () => {
  assert.equal(live(), "TOR 1–4 CAR · 2nd 8:46  +2")
  assert.equal(live({ barMore: false }), "TOR 1–4 CAR · 2nd 8:46")
  assert.equal(live({ barClock: false }, "live", 0), "TOR 1–4 CAR")
  assert.equal(live({ barScore: false }), "TOR @ CAR · 2nd 8:46  +2")
  assert.equal(live({ barLiveTeams: "opponent" }), "4–1 vs TOR · 2nd 8:46  +2", "our score first")
  assert.equal(live({ barLiveTeams: "off", barMore: false }), "4–1 · 2nd 8:46")
  assert.equal(live({ barLiveTeams: "off", barScore: false, barClock: false, barMore: false }), "")
})

test("breaks, shootouts and the end", () => {
  assert.deepEqual(["int", "so", "final"].map(name => live({}, name, 0)),
    ["TOR 1–4 CAR · 2nd INT", "TOR 4–4 CAR · SO", "TOR 2–4 CAR · Final"])
})

test("little room, and the whole of it", () => {
  assert.equal(BarLine.join(BarLine.live(Demo.game("live"), BarLine.brief(config()), 2, strings)), "TOR 1–4 CAR")
  const all = { ...config({ barScore: false, barClock: false }), ...BarLine.FULL }
  assert.equal(BarLine.join(BarLine.live(Demo.game("live"), all, 2, strings)), "TOR 1–4 CAR · 2nd 8:46  +2")
})

test("the logo is the top team's, but for another's game day", () => {
  const logo = (more, away, home, today) =>
    BarLine.logoTeam(config({ teams: ["CAR", "BOS"], ...more }), away && BarLine.sides({ away, home }), today)
  assert.equal(logo({}, null), "CAR", "nothing coming up")
  assert.equal(logo({}, "BOS", "NYR", false), "CAR", "that's days off")
  assert.equal(logo({}, "BOS", "NYR", true), "BOS")
  assert.equal(logo({}, "BOS", "CAR", true), "CAR", "each other")
  assert.equal(logo({ barNextTeams: "opponent" }, "BOS", "NYR", false), "BOS", "beside @ NYR, it has to be")
  assert.equal(logo({ teams: [] }, "BOS", "NYR", false), "NYR", "with only games to follow, the home team's")
  assert.equal(logo({ teams: [] }, null), "")
  assert.equal(logo({ barLogo: "SEA" }, "BOS", "NYR", true), "SEA")
})
