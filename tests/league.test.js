// node tests/league.test.js
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const load = (file, globals) => {
  const src = fs.readFileSync(path.join(__dirname, "..", file), "utf8").replace(/^\.(pragma|import).*$/gm, "")
  const c = Object.assign({}, globals); vm.createContext(c); vm.runInContext(src, c); return c
}
const M = load("Model.js"), L = load("League.js", { Model: M })
const eq = (a, b) => assert.deepEqual(JSON.parse(JSON.stringify(a)), b)
const H = 3600000, now = Date.parse("2026-12-27T01:00:00Z")

// Teams: all 32, each with colors
assert.equal(L.TEAMS.length, 32)
L.TEAMS.forEach(t => assert.ok(M.COLORS[t.abbrev], t.abbrev))

// Settings
eq(L.readSettings(null), { teams: [], favorites: [], autoRefresh: true })
eq(L.readSettings({ teams: "car, bos BOS xyz" }), { teams: ["CAR", "BOS"], favorites: ["CAR"], autoRefresh: true })
eq(L.readSettings({ teams: ["CAR", "BOS"], favorites: ["BOS", "TOR"], autoRefresh: false }),
  { teams: ["CAR", "BOS"], favorites: ["BOS"], autoRefresh: false })
eq(L.readSettings({ teams: ["CAR"], favorites: [] }).favorites, [])

// Schedule
const raw = (id, away, home, hours, state, more) => Object.assign({ id, startTimeUTC: new Date(now + hours * H).toISOString(),
  gameState: state, gameScheduleState: "OK", awayTeam: { abbrev: away, score: 1 }, homeTeam: { abbrev: home, score: 2 } }, more)
const week = (games, next) => JSON.stringify({ nextStartDate: next, gameWeek: [{ date: "2026-12-26", games }] })
const w = L.parseWeek(week([
  raw(2026020001, "BOS", "TOR", -1, "LIVE"), raw(2026020002, "CAR", "NYR", -1, "LIVE"),
  raw(2026020003, "DAL", "STL", -1, "LIVE"), raw(2026020004, "CAR", "BOS", 48, "FUT"),
  raw(2026020005, "SEA", "CAR", 24, "FUT", { gameScheduleState: "PPD" }),
  raw(2026020006, "VAN", "CAR", -5, "OFF"), raw(2026020007, "<img src=x>", "CAR", 1, "FUT"),
  raw(2026020008, "VGK", "CAR", 0.1, "FUT", { gameScheduleState: "TBD" })
], "2027-01-02"))
assert.equal(w.next, "2027-01-02"); assert.equal(w.games.length, 7)
assert.equal(L.parseWeek("nope"), null); assert.equal(L.parseWeek(week([], "../x")).next, "")
const games = L.joinWeeks([w.games]), T = ["CAR", "BOS"]
const ids = l => Array.from(l, g => +g.id - 2026020000)
eq(ids(L.active(games, T, now)), [2, 1])
eq(ids(L.active(games, ["BOS", "CAR"], now)), [1, 2])
eq(ids(L.active(games, [], now)), [])
eq(ids(L.upcoming(games, T, now, 5)), [8, 4])          // the postponed game isn't next
eq(ids(L.finals(games, T, now)), [6])
// Live beats a higher ranked game that hasn't started
const pre = L.joinWeeks([L.parseWeek(week([raw(2026020001, "BOS", "TOR", -1, "LIVE"), raw(2026020002, "CAR", "NYR", 0.1, "PRE")])).games])
eq(ids(L.active(pre, T, now)), [1, 2])
// A repeat on a later page replaces the first
assert.equal(L.joinWeeks([w.games, [Object.assign({}, w.games[0], { state: "OFF" })]]).length, 7)

// Picking
const act = L.active(games, T, now)
assert.equal(L.pick(act, "").id, "2026020002"); assert.equal(L.pick(act, "2026020001").id, "2026020001")
assert.equal(L.pick(act, "2026020099").id, "2026020002"); assert.equal(L.pick([], "x"), null)
// Two tracked teams in one game: cheer for the higher ranked
assert.equal(L.ourSide(games.find(g => g.id === "2026020004"), T), "away")
assert.equal(L.ourSide(games.find(g => g.id === "2026020004"), ["BOS", "CAR"]), "home")
assert.equal(L.ourSide(games.find(g => g.id === "2026020003"), T), "")

// Readings
const score = (away, home, more) => Object.assign(raw(2026020002, "CAR", "NYR", -1, "LIVE"), {
  awayTeam: { abbrev: "CAR", score: away }, homeTeam: { abbrev: "NYR", score: home },
  periodDescriptor: { number: 2, periodType: "REG" }, clock: { secondsRemaining: 600, running: true } }, more)
const read = g => L.parseScores(JSON.stringify({ games: [g] }))[0]
const a = read(score(1, 1)), b = read(score(2, 1, { clock: { secondsRemaining: 500 } }))
eq(L.goalsBetween(a, b), ["away"]); eq(L.goalsBetween(b, a), []); eq(L.goalsBetween(undefined, b), [])
eq(L.goalsBetween(a, read(score(2, 2))), ["away", "home"])
eq(L.goalsBetween(a, read(score(2, 1, { periodDescriptor: { number: 5, periodType: "SO" } }))), [])
assert.ok(L.isStale(b, a, false)); assert.ok(!L.isStale(b, a, true)); assert.ok(!L.isStale(a, b, false))
assert.ok(L.isStale(read(score(2, 1, { gameState: "OFF" })), b, false))
const over = L.withReadings(games, { 2026020002: read(score(4, 1, { gameState: "FINAL" })), 2026020005: Object.assign(read(score(0, 0)), { state: "LIVE" }) })
assert.equal(over.find(g => g.id === "2026020002").state, "FINAL"); assert.equal(over.find(g => g.id === "2026020002").awayScore, 4)
assert.equal(over.find(g => g.id === "2026020005").state, "PPD")
assert.equal(games.find(g => g.id === "2026020002").state, "LIVE")   // the schedule isn't touched

// Cache
const back = L.readCache(L.writeCache(games, { CAR: "22-4-3", BOS: "<b>", XXX: "1-1-1" }, now), now + H)
assert.equal(back.games.length, 7); eq(back.records, { CAR: "22-4-3" })
const wasLive = back.games.find(g => g.id === "2026020002")
assert.equal(wasLive.state, "FUT"); assert.equal(wasLive.homeScore, 0)
eq(ids(L.active(back.games, T, now + H)), [2, 1])       // still fetched at once
assert.equal(L.readCache("", now), null); assert.equal(L.readCache("{", now), null)
assert.equal(L.readCache(L.writeCache(games, {}, now - 40 * 24 * H), now), null)
assert.equal(L.readCache(JSON.stringify({ version: 1, saved: now, games: [{ id: "x" }, null, 5] }), now).games.length, 0)
console.log("league ok")
