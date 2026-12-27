const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Month = load("lib/Month.js")

const at = (year, month, date, hour = 12) => new Date(year, month - 1, date, hour).getTime()
const span = (ms, firstDay) => {
  const days = Month.days(ms, firstDay)
  return [Month.key(days[0]), Month.key(days[days.length - 1]), days.length]
}

test("whole weeks around a month, from either first day", () => {
  assert.deepEqual(span(at(2027, 1, 16), 0), ["2026-12-27", "2027-02-06", 42])
  assert.deepEqual(span(at(2027, 1, 16), 1), ["2026-12-28", "2027-01-31", 35])
  assert.deepEqual(span(at(2027, 2, 1), 1), ["2027-02-01", "2027-02-28", 28])
  const march = Month.days(at(2027, 3, 1), 0).map(Month.key)
  assert.equal(new Set(march).size, march.length, "also when the clocks change")
})

test("the current month from this week on, five at least", () => {
  const ahead = (...date) => {
    const days = Month.ahead(at(...date), 0)
    return [Month.key(days[0]), Month.key(days[days.length - 1]), days.length]
  }
  assert.deepEqual(ahead(2026, 12, 30), ["2026-12-27", "2027-01-30", 35])
  assert.deepEqual(ahead(2027, 1, 1), ["2026-12-27", "2027-02-06", 42])
})

test("a month and a day on, over the end of the year", () => {
  assert.equal(Month.key(Month.first(at(2026, 12, 31), 1)), "2027-01-01")
  assert.equal(Month.key(Month.noon(at(2026, 12, 31, 23), 1)), "2027-01-01")
})

test("a game goes by your own day, or the league's without a time", () => {
  const late = { id: "a", day: "2026-12-26", start: at(2026, 12, 27, 1) }
  const found = Month.byDay([late, { ...late, id: "b", tbd: true }])
  assert.deepEqual([found["2026-12-27"].map(g => g.id), found["2026-12-26"].map(g => g.id)], [["a"], ["b"]])
})
