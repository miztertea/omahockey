const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Schedule = load("data/Schedule.js"), Cache = load("data/Cache.js"), Game = load("data/Game.js")

const HOUR = 3600000, now = Date.parse("2026-12-27T01:00:00Z")
const follow = (teams, games = {}, favorites = teams) => ({ teams, favorites, games })
const TEAMS = follow(["CAR", "BOS"])

const raw = (id, away, home, hours, gameState, more) => ({
  id: 2026020000 + id, startTimeUTC: new Date(now + hours * HOUR).toISOString(), gameState, gameScheduleState: "OK",
  awayTeam: { abbrev: away, score: 1 }, homeTeam: { abbrev: home, score: 2 }, ...more
})
const week = (games, nextStartDate) => JSON.stringify({ nextStartDate, gameWeek: [{ date: "2026-12-26", games }] })
const schedule = (...games) => Schedule.join([Schedule.parseWeek(week(games)).games])
const ids = games => games.map(game => Number(game.id) - 2026020000)
const byId = (games, id) => games.find(game => ids([game])[0] === id)

const LIVE_BOS = 1, LIVE_CAR = 2, LIVE_OTHERS = 3, FAR = 4, POSTPONED = 5, OVER = 6, TIME_UNKNOWN = 8
const season = [
  raw(LIVE_BOS, "BOS", "TOR", -1, "LIVE"), raw(LIVE_CAR, "CAR", "NYR", -1, "LIVE"),
  raw(LIVE_OTHERS, "DAL", "STL", -1, "LIVE"), raw(FAR, "CAR", "BOS", 48, "FUT"),
  raw(POSTPONED, "SEA", "CAR", 24, "FUT", { gameScheduleState: "PPD" }), raw(OVER, "VAN", "CAR", -5, "OFF"),
  raw(7, "<img src=x>", "CAR", 1, "FUT"), raw(TIME_UNKNOWN, "VGK", "CAR", 0.1, "FUT", { gameScheduleState: "TBD" })
]
const games = schedule(...season)

test("a week of the schedule", () => {
  const page = Schedule.parseWeek(week(season, "2027-01-02"))
  assert.equal(page.next, "2027-01-02")
  assert.equal(page.from, "2026-12-26")
  assert.equal(page.games.length, 7, "all but the one with no real team")
  assert.equal(Schedule.parseWeek("nope"), null)
  assert.equal(Schedule.parseWeek(week([], "../x")).next, "")
})

test("a repeat on a later page replaces the first", () => {
  const joined = Schedule.join([games, [{ ...games[0], state: "OFF" }]])
  assert.equal(joined.length, games.length)
  assert.equal(joined.find(game => game.id === games[0].id).state, "OFF")
})

test("active games: the top team's first, but a live one before one that hasn't begun", () => {
  assert.deepEqual(ids(Schedule.active(games, TEAMS, now)), [LIVE_CAR, LIVE_BOS])
  assert.deepEqual(ids(Schedule.active(games, follow(["BOS", "CAR"]), now)), [LIVE_BOS, LIVE_CAR])
  assert.deepEqual(Schedule.active(games, follow([]), now), [])
  const warmup = schedule(raw(1, "BOS", "TOR", -1, "LIVE"), raw(2, "CAR", "NYR", 0.1, "PRE"))
  assert.deepEqual(ids(Schedule.active(warmup, TEAMS, now)), [1, 2])
})

test("upcoming games: not a postponed one, and by team at the same time", () => {
  assert.deepEqual(ids(Schedule.upcoming(games, TEAMS, now)), [TIME_UNKNOWN, FAR])
  const tie = schedule(raw(1, "NYI", "BOS", 48, "FUT"), raw(2, "PIT", "CAR", 48, "FUT"))
  assert.deepEqual(ids(Schedule.upcoming(tie, TEAMS, now)), [2, 1])
  assert.deepEqual(ids(Schedule.upcoming(tie, follow(["BOS", "CAR"]), now)), [1, 2])
})

test("starting soon: within the minutes asked for, at a time that's known", () => {
  const minutes = (id, m, more) => ({ ...games[0], id, away: "PIT", home: "CAR", state: "FUT", tbd: false,
    start: now + m * 60000, ...more })
  const soon = Schedule.startingSoon([minutes("a", 15), minutes("b", 16), minutes("c", -1),
    minutes("d", 5, { state: "PPD" }), minutes("e", 5, { tbd: true }), minutes("f", 5, { away: "NYI", home: "BOS" }),
    minutes("g", 1, { state: "PRE" })], follow(["CAR"]), now, 15)
  assert.deepEqual(soon.map(game => game.id).sort(), ["a", "g"])
})

test("results are all of those that are over, and finals only tonight's", () => {
  const list = schedule(raw(1, "CAR", "NYR", -80, "OFF"), raw(2, "BOS", "TOR", -30, "FINAL"),
    raw(3, "DAL", "STL", -5, "OFF"), raw(4, "VAN", "CAR", -5, "OFF"))
  assert.deepEqual(ids(Schedule.results(list, TEAMS)), [4, 2, 1])
  assert.deepEqual(ids(Schedule.finals(list, TEAMS, now)), [4])
})

test("around the league: the others' games of the day, those on now first", () => {
  const on = (id, day, hours, state, more) => ({
    ...games[0], id: String(2026020000 + id), day, away: "DAL", home: "STL", start: now + hours * HOUR, state, ...more
  })
  const list = [
    on(1, "2026-12-25", -26, "OFF"), on(2, "2026-12-26", -7, "OFF"), on(3, "2026-12-26", -2, "LIVE"),
    on(4, "2026-12-26", -1, "PPD"), on(5, "2026-12-26", -1, "LIVE", { away: "CAR" }), on(6, "2026-12-26", 1, "FUT"),
    on(7, "2026-12-27", 18, "FUT")
  ]
  assert.deepEqual(ids(Schedule.around(list, TEAMS, now)), [3, 6, 2])
  // Still the same day while its last game is on, and then the next.
  assert.deepEqual(ids(Schedule.around(list, TEAMS, now + 6 * HOUR)), [3, 6, 2])
  assert.deepEqual(ids(Schedule.around(list, TEAMS, now + 10 * HOUR)), [7])
  assert.deepEqual(list.filter(game => Schedule.isOn(game, now)).map(({ id }) => id.slice(-1)), ["3", "5"])
})

test("the arena and the channels, from the league and from the cache", () => {
  const [game] = schedule(raw(1, "CAR", "NYR", 1, "FUT", {
    venue: { default: "Madison Square Garden" }, tvBroadcasts: [{ network: "MSG", countryCode: "US" }, null, {}]
  }))
  assert.deepEqual([game.arena, game.tv], ["Madison Square Garden", [{ network: "MSG", country: "US" }]])
  assert.deepEqual(Schedule.clean(game), game)
})

const reading = (state, away, home) => ({
  state, away: { score: away }, home: { score: home }, period: 2, periodType: "REG", maxRegulation: 3,
  seconds: 600, running: true, intermission: false, taken: now
})

test("readings are laid over the schedule, without touching it", () => {
  const over = Schedule.withReadings(games, {
    [2026020000 + LIVE_CAR]: reading("FINAL", 4, 1), [2026020000 + POSTPONED]: reading("LIVE", 0, 0)
  })
  assert.deepEqual([byId(over, LIVE_CAR).state, byId(over, LIVE_CAR).awayScore], ["FINAL", 4])
  assert.equal(byId(over, POSTPONED).state, "PPD", "off stays off")
  assert.equal(byId(games, LIVE_CAR).state, "LIVE")
})

test("the board: on now, later tonight, finished, with a clock that runs", () => {
  const board = Schedule.board(games, TEAMS, { [2026020000 + LIVE_CAR]: reading("LIVE", 1, 1) }, now)
  assert.deepEqual(ids(board), [LIVE_CAR, LIVE_BOS, TIME_UNKNOWN, OVER])
  const [line, unheard] = board
  assert.equal(Game.secondsLeft(line, now + 5000), 595)
  assert.equal(Game.secondsLeft(line, now - 5000), 600)
  assert.equal(Game.secondsLeft({ ...line, running: false }, now + 5000), 600)
  assert.equal(unheard.seconds, -1)
})

test("the cache comes back, with live games to be asked about again", () => {
  const text = Cache.write(games, [{ abbrev: "CAR", wins: 22, streak: "<b>" }, { abbrev: "XXX" }, null], null, now)
  const back = Cache.read(text, now + HOUR)
  assert.equal(back.games.length, games.length)
  assert.deepEqual(back.standings.map(({ abbrev, wins, streak }) => [abbrev, wins, streak]), [["CAR", 22, ""]])
  assert.deepEqual([byId(back.games, LIVE_CAR).state, byId(back.games, LIVE_CAR).homeScore], ["FUT", 0])
  assert.deepEqual(ids(Schedule.active(back.games, TEAMS, now + HOUR)), [LIVE_CAR, LIVE_BOS])
})

test("a cache that's broken or old is no use", () => {
  assert.equal(Cache.read("", now), null)
  assert.equal(Cache.read("{", now), null)
  assert.equal(Cache.read(Cache.write(games, [], null, now - 40 * 24 * HOUR), now), null)
  const junk = JSON.stringify({ version: 1, saved: now, games: [{ id: "x" }, null, 5] })
  assert.deepEqual(Cache.read(junk, now).games, [])
})

test("a game followed for itself is in all the lists, after your teams'", () => {
  const list = schedule(raw(1, "DAL", "STL", -1, "LIVE"), raw(2, "BOS", "TOR", -1, "LIVE"),
    raw(3, "VGK", "SEA", 30, "FUT"), raw(4, "EDM", "CGY", 31, "FUT"), raw(5, "NYI", "NYR", -5, "OFF"))
  const mine = follow(["CAR", "BOS"], { 2026020001: true, 2026020003: true, 2026020005: true })
  assert.deepEqual(ids(Schedule.active(list, mine, now)), [2, 1])
  assert.deepEqual(ids(Schedule.upcoming(list, mine, now)), [3])
  assert.deepEqual(ids(Schedule.startingSoon(list, mine, now, 31 * 60)), [3])
  assert.deepEqual(ids(Schedule.finals(list, mine, now)), [5])
  assert.deepEqual(ids(Schedule.results(list, mine)), [], "those are about your teams")
  assert.deepEqual(ids(Schedule.around(list, mine, now)), [4, 5], "back once it's over")
})

test("a team's game with the bell off comes last, and quietly", () => {
  const list = schedule(raw(1, "CAR", "NYR", -1, "LIVE"), raw(2, "DAL", "STL", -1, "LIVE"),
    raw(3, "PIT", "CAR", 0.1, "FUT"))
  const mine = follow(["CAR"], { 2026020001: false, 2026020002: true, 2026020003: false })
  assert.deepEqual(ids(Schedule.active(list, mine, now)), [2, 1, 3])
  assert.deepEqual(Schedule.startingSoon(list, mine, now, 15), [])
})

test("the bell of a game goes back to its teams' own way", () => {
  const [car, dal] = schedule(raw(1, "CAR", "NYR", 1, "FUT"), raw(2, "DAL", "STL", 2, "FUT"))
  const press = (game, games) => ({ ...Schedule.switchBell(game, follow(["CAR"], games)) })
  assert.deepEqual([press(car, {}), press(car, { 2026020001: false })], [{ 2026020001: false }, {}])
  assert.deepEqual([press(dal, {}), press(dal, { 2026020002: true })], [{ 2026020002: true }, {}])
})

test("one game by itself", () => {
  const landing = { ...raw(9, "CAR", "NYR", 900, "FUT"), gameDate: "2027-02-01" }
  assert.deepEqual(ids([Schedule.parseGame(JSON.stringify(landing))]), [9])
  assert.equal(Schedule.parseGame("sorry"), null)
})

test("on the radio from half an hour before, those you follow first", () => {
  const at = (id, away, home, minutes, state) =>
    ({ id, away, home, state, start: now + minutes * 60000, tbd: false })
  const list = [at("a", "DAL", "STL", -60, "LIVE"), at("b", "CAR", "NYR", 30, "FUT"), at("c", "EDM", "CGY", 31, "FUT"),
    at("d", "VAN", "SEA", -200, "FINAL"), at("e", "OTT", "BUF", -300, "LIVE"), at("f", "UTA", "SJS", 10, "PPD")]
  assert.deepEqual(Schedule.onAir(list, TEAMS, now).map(({ id }) => id), ["b", "e", "a"])
})

test("a final score gives way to the next game after a while", () => {
  const MINUTE = 60000, over = byId(games, OVER), live = byId(games, LIVE_CAR)
  const shown = (minutesAgo, minutes) => Schedule.isJustOver(over, now - minutesAgo * MINUTE, minutes, now)
  assert.deepEqual([shown(29, 30), shown(30, 30), shown(0, 0)], [true, false, false])
  const guessed = hours => Schedule.isJustOver(over, undefined, 30, over.start + hours * HOUR)
  assert.deepEqual([guessed(2), guessed(3), guessed(3.5)], [true, true, false], "nobody heard the horn")
  assert.equal(Schedule.isJustOver(live, undefined, 30, now), false)
})

test("called off is news once, before or during the game", () => {
  const now = Date.parse("2026-12-28T20:00:00Z"), off = Schedule.newlyOff
  const at = (state, hours = 1) => [{ id: "1", state, start: now - hours * 3600000 }]
  for (const state of ["FUT", "PRE", "LIVE", "CRIT"]) assert.equal(off(at(state), at("SUSP"), now).length, 1, state)
  for (const state of ["PPD", "SUSP", "FINAL"]) assert.equal(off(at(state), at("PPD"), now).length, 0, state)
  assert.equal(off(at("FUT", 200), at("PPD", 200), now).length, 0, "last week's, out of the cache")
})
