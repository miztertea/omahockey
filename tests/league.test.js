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
const lists = raw => { const s = L.readSettings(raw); return { teams: s.teams, favorites: s.favorites, autoRefresh: s.autoRefresh } }
eq(lists(null), { teams: [], favorites: [], autoRefresh: true })
eq(lists({ teams: "car, bos BOS xyz" }), { teams: ["CAR", "BOS"], favorites: ["CAR"], autoRefresh: true })
eq(lists({ teams: ["CAR", "BOS"], favorites: ["BOS", "TOR"], autoRefresh: false }),
  { teams: ["CAR", "BOS"], favorites: ["BOS"], autoRefresh: false })
eq(L.readSettings({ teams: ["CAR"], favorites: [] }).favorites, [])
const cfg = L.readSettings({ size: "huge", monitor: "<b>", showGoals: false })
eq([cfg.size, cfg.monitor, cfg.showGoals, cfg.showAtPuckDrop], ["medium", "", false, true])
eq(["faceoff", "nope", "constructor", null].map(v => L.readSettings({ style: v }).style), ["faceoff", "barnburner", "barnburner", "barnburner"])
Object.values(L.STYLES).forEach(f => assert.ok(fs.existsSync(path.join(__dirname, "..", "bugs", f + ".qml")), f))
eq([{}, { x: -0.51239, edge: "bottom" }, { x: 7, edge: "left" }, { x: "<b>" }, { x: null }].map(s => { const c = L.readSettings(s); return [c.x, c.edge] }),
  [[0, "top"], [-0.512, "bottom"], [1, "top"], [0, "top"], [0, "top"]])
eq(["live", "never", "<b>", null].map(v => L.readSettings({ barText: v }).barText), ["live", "never", "always", "always"])
eq([undefined, null, "x", -1, 0.1, 9, "1.234"].map(L.cleanScale), [1, 1, 1, 1, 0.5, 3, 1.23])
eq([{}, { size: "large" }, { size: "custom", scale: 1.6 }, { size: "large", scale: 2 }].map(s => L.sizeFactor(L.readSettings(s))), [1, 1.25, 1.6, 1.25])
const C = (teams, favorites) => ({ teams, favorites })
eq(L.toggleTeam(C([], []), "BOS"), C(["BOS"], ["BOS"]))
eq(L.toggleTeam(C(["BOS"], ["BOS"]), "CAR"), C(["BOS", "CAR"], ["BOS"]))
eq(L.toggleTeam(C(["BOS", "CAR"], ["BOS"]), "BOS"), C(["CAR"], []))
eq(L.toggleTeam(C(["BOS"], []), "ZZZ"), C(["BOS"], []))
eq(L.toggleFavorite(C(["BOS", "CAR"], ["BOS"]), "CAR"), C(["BOS", "CAR"], ["BOS", "CAR"]))
eq(L.toggleFavorite(C(["BOS", "CAR"], ["BOS"]), "BOS"), C(["BOS", "CAR"], []))
eq(L.moveUp(C(["BOS", "CAR"], ["BOS"]), "CAR"), C(["CAR", "BOS"], ["BOS"]))
eq(L.moveUp(C(["BOS", "CAR"], []), "BOS"), C(["BOS", "CAR"], []))
eq(["DET", "CAR", "STL", "VGK"].map(L.nickname), ["Red Wings", "Canes", "Blues", "Golden Knights"])

const N = s => { const c = L.readSettings(s); return [c.notifications, c.notifySoon, c.notifyStart, c.notifyGoals, c.notifyAgainst, c.notifyFinal] }
eq(N({}), [false, true, true, true, false, true])
eq(N({ notifications: "yes", notifySoon: false, notifyAgainst: true, notifyFinal: false }), [false, false, true, true, true, false])
assert.equal(L.noMarkup('<img src="x">A&amp;B'), 'img src="x"Aamp;B')
{
  const r = { away: { abbrev: "PIT", score: 0 }, home: { abbrev: "CAR", score: 2 }, events: [{ kind: "goal", team: "CAR", who: "Aho" }, { kind: "pen", team: "CAR", who: "Slavin" }] }
  assert.equal(L.lastScorer(r, "home"), "", "the second goal isn't listed yet")
  r.events.push({ kind: "goal", team: "CAR", who: "Jarvis" })
  assert.equal(L.lastScorer(r, "home"), "Jarvis")
  const at = (id, min, more) => Object.assign({ id, away: "PIT", home: "CAR", state: "FUT", tbd: false, start: now + min * 60000 }, more)
  eq(L.soon([at("a", 15), at("b", 16), at("c", -1), at("d", 5, { state: "PPD" }), at("e", 5, { tbd: true }), at("f", 5, { away: "NYI", home: "BOS" }), at("g", 1, { state: "PRE" })], ["CAR"], now).map(g => g.id), ["a", "g"])
}
assert.equal(L.plainSpaces("7:00\u202fPM"), "7:00 PM")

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

// At the same time, the higher ranked team comes first
const tie = L.joinWeeks([L.parseWeek(week([raw(2026020001, "NYI", "BOS", 48, "FUT"), raw(2026020002, "PIT", "CAR", 48, "FUT")])).games])
eq(ids(L.upcoming(tie, T, now, 5)), [2, 1]); eq(ids(L.upcoming(tie, ["BOS", "CAR"], now, 5)), [1, 2])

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

// The board: on now, later tonight, finished
const bd = L.board(games, T, { 2026020002: Object.assign(a, { taken: now }) }, now)
eq(ids(bd), [2, 1, 8, 6])
assert.equal(L.clockNow(bd[0], now + 5000), 595); assert.equal(L.clockNow(Object.assign({}, bd[0], { running: false }), now + 5000), 600)
assert.equal(L.clockNow(bd[0], now - 5000), 600)

// What a reply says about when to ask again
eq(L.splitReply('{"a":1}\n7|no-transform, max-age=19, s-maxage=19|W/"6b"'), { body: '{"a":1}', age: 7, left: 12, tag: 'W/"6b"' })
eq(L.splitReply("{}\n|max-age=14|"), { body: "{}", age: 0, left: 14, tag: "" })
assert.equal(L.splitReply("{}\n30|max-age=19|x").left, 0); assert.equal(L.splitReply("{}\n0|max-age=86400|x").left, 60)
assert.equal(L.splitReply("{}\n||").left, -1); assert.equal(L.splitReply("{}\n<b>|no-store|x").left, -1)
eq(L.splitReply("{}"), { body: "{}", age: 0, left: -1, tag: "" }); assert.equal(L.splitReply(null).body, "")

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
