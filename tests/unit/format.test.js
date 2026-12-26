const test = require("node:test"), assert = require("node:assert/strict")
const { load, strings } = require("../load")
const Format = load("lib/Format.js")

const HOUR = 3600000

test("the clock", () => {
  assert.deepEqual([799, 5.2, 0, -3, 1200].map(Format.clock), ["13:19", "0:06", "0:00", "0:00", "20:00"])
})

test("the time of day, without the narrow space", () => {
  assert.equal(Format.timeOfDay(new Date(2026, 11, 26, 19).getTime(), "en_US"), "7:00 PM")
  assert.equal(Format.startTime({ tbd: true }, strings, "en_US"), strings.t("tbd"))
})

test("days go by the calendar", () => {
  const late = new Date(2026, 11, 26, 23, 30).getTime()
  assert.equal(Format.daysBetween(late, late + HOUR), 1)
  assert.equal(Format.day(late, late, strings), "Today")
  assert.equal(Format.day(late + HOUR, late, strings), "Tomorrow")
})

test("periods and finals", () => {
  const game = (period, periodType, maxRegulation = 3) => ({ period, periodType, maxRegulation })
  const period = (...args) => Format.period(game(...args), strings)
  assert.deepEqual([period(1, "REG"), period(3, "REG"), period(4, "OT"), period(5, "OT"), period(5, "SO")],
    ["1st", "3rd", "OT", "2OT", "SO"])
  assert.equal(Format.final(game(3, "REG"), strings), "Final")
  assert.equal(Format.final(game(4, "OT"), strings), "Final/OT")
  assert.equal(Format.final(game(5, "SO"), strings), "Final/SO")
})

test("the score", () => {
  assert.equal(Format.score({ away: { abbrev: "TOR", score: 1 }, home: { abbrev: "CAR", score: 4 } }), "TOR 1–4 CAR")
})

test("no markup in a notification", () => {
  assert.equal(Format.withoutMarkup('<img src="x">A&amp;B'), 'img src="x"Aamp;B')
})

test("a countdown", () => {
  const until = minutes => Format.countdown(minutes * 60000, strings)
  assert.deepEqual([0.2, 14, 60, 134, 1440, 3079].map(until),
    ["in 1m", "in 14m", "in 1h 0m", "in 2h 14m", "in 1d 0h", "in 2d 3h"])
})
