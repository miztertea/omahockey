const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Season = load("data/Season.js")

const HOUR = 3600000, now = Date.parse("2026-12-27T18:00:00Z"), today = "2026-12-27"
const game = (id, day, state = "FUT") => ({
  id: String(2026020000 + id), day, start: Date.parse(day + "T23:00:00Z"), state, tbd: false, away: "CAR", home: "BOS",
  awayScore: 0, homeScore: 0, extra: "", arena: "TD Garden", tv: []
})
const page = (next, ...games) => ({ next, games })
const ids = ({ games }) => games.map(({ id }) => Number(id) - 2026020000)
const lay = (season, from, more, at = now) => Season.withPage(season, from, more, today, at)

test("days go over months, years and the change of the clocks", () => {
  assert.equal(Season.shift("2026-12-27", 7), "2027-01-03")
  assert.equal(Season.shift("2027-03-15", -14), "2027-03-01")
  assert.deepEqual(["2026-08-31", "2026-09-01", "2027-04-10"].map(Season.begin),
    ["2025-09-01", "2026-09-01", "2026-09-01"])
})

test("a page is all there is of its days", () => {
  const first = lay(Season.NOTHING, today, page("2027-01-03", game(1, "2026-12-28"), game(2, "2026-12-30")))
  assert.deepEqual([ids(first), Object.keys(first.ages).length, first.end], [[1, 2], 7, ""])
  const moved = lay(first, today, page("2027-01-03", game(1, "2026-12-29")))
  assert.deepEqual(ids(moved), [1], "a game that was called off is gone")
  const last = lay(moved, "2027-01-03", page("", game(3, "2027-01-05")))
  assert.deepEqual([ids(last), last.end], [[1, 3], "2027-01-10"])
  assert.equal(lay(last, today, page("2027-01-03")).end, "2027-01-10", "an earlier page doesn't know")
  assert.equal(lay(last, "2026-12-13", page("")).end, "2027-01-10", "nor one that's past")
  assert.equal(lay(last, "2027-01-03", page("2027-02-01")).end, "", "it goes on after all")
})

test("a day is asked for again when it can have changed", () => {
  const all = { games: [game(1, "2026-12-20", "OFF"), game(2, "2026-12-26", "LIVE")], ages: {}, end: "2027-03-01" }
  const from = "2026-12-20"
  for (let day = from; day < all.end; day = Season.shift(day, 1)) all.ages[day] = now
  const due = hours => Season.due(all, today, from, "2027-06-01", now + hours * HOUR)
  assert.deepEqual([0.5, 2].map(due), ["", "2026-12-26"], "one that wasn't over")
  all.games[1].state = "OFF"
  assert.deepEqual([2, 13, 1000].map(due), ["", "2027-01-03", "2027-01-03"], "and over, never")
  assert.equal(Season.due(all, today, "2027-01-17", "2027-06-01", now + 13 * HOUR), "", "further off, not so soon")
  assert.equal(Season.due(all, today, "2027-01-17", "2027-06-01", now + 73 * HOUR), "2027-01-17")
})

test("what's near goes on to the next game, however far", () => {
  const summer = lay(Season.NOTHING, today, page("2027-02-10"))
  assert.equal(Season.dueNear({ ...summer, ages: { ...summer.ages } }, today, now), "2026-12-13", "the results first")
  const behind = lay(lay(summer, "2026-12-13", page("2026-12-20")), "2026-12-20", page(today))
  assert.equal(Season.dueNear(behind, today, now), "2027-02-10", "over a long break in one go")
  const found = lay(behind, "2027-02-10", page("2027-02-17", game(1, "2027-02-12")))
  assert.deepEqual(Season.near(found, today), ["2026-12-13", "2027-03-05"])
  assert.equal(Season.dueNear(found, today, now), "2027-02-17")
})

test("it comes back from the disk, and junk doesn't", () => {
  const season = lay(Season.NOTHING, today, page("", game(1, "2026-12-28"), game(2, "2026-12-27", "LIVE")))
  const back = Season.read(Season.write(season), now)
  assert.deepEqual([back.ages, back.end], [season.ages, season.end])
  assert.deepEqual(back.games.map(({ state }) => state), ["FUT", "FUT"], "a live one has moved on")
  assert.equal(back.games[1].arena, "TD Garden")
  for (const junk of ["", "{", "[]", '{"version":2}']) assert.equal(Season.read(junk, now), Season.NOTHING)
  const odd = { version: 1, end: "<b>", ages: { x: 1, "2026-12-27": now + HOUR }, games: [null, ["x"], 5] }
  assert.deepEqual(Season.read(JSON.stringify(odd), now), { games: [], ages: {}, end: "" })
})
