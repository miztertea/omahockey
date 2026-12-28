const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const { table, goals } = load("data/Linescore.js"), Demo = load("lib/Demo.js")
const plain = value => JSON.parse(JSON.stringify(value))

const game = changes => Object.assign(Demo.game("live"), changes)
const goal = (period, team) => ({ kind: "goal", period, team })

test("goals and shots by period, and none for one that's still to come", () => {
  const { periods, away, home } = plain(table(game()))
  assert.deepEqual(periods.map(({ period }) => period), [1, 2, 3])
  assert.deepEqual([away.goals, home.goals], [[0, 1, null], [2, 2, null]])
  assert.deepEqual([away.shots, home.shots], [[6, 7, null], [6, 6, null]])
})

test("all of overtime is one, and a shootout is a goal for the winner", () => {
  const events = [goal(1, "TOR"), goal(3, "CAR"), goal(6, "CAR")]
  const long = plain(table(game({ period: 6, periodType: "OT", events })))
  assert.deepEqual([long.periods.length, long.away.goals, long.home.goals], [4, [1, 0, 0, 0], [0, 0, 1, 1]])

  const score = { away: { abbrev: "TOR", score: 1 }, home: { abbrev: "CAR", score: 2 } }
  const decided = game({ period: 5, periodType: "SO", events: [goal(1, "TOR"), goal(3, "CAR")], ...score })
  assert.equal(plain(table(decided)).home.goals[4], null, "not before it's over")
  const won = plain(table(Object.assign(decided, { state: "FINAL" })))
  assert.deepEqual([won.away.goals, won.home.goals], [[1, 0, 0, 0, 0], [0, 0, 1, 0, 1]])
  assert.equal(won.home.shots[4], null)
})

test("nothing is made up before the plays are in", () => {
  assert.deepEqual(plain(table(game({ feed: "scores", events: [], marks: [] })).home.goals), [null, null, null])
})

test("each goal has the score it made it", () => {
  assert.deepEqual(plain(goals(game()).map(({ who, score }) => [who, ...score])),
    [["Aho", 0, 1], ["Svechnikov", 0, 2], ["Matthews", 1, 2], ["Jarvis", 1, 3], ["Stankoven", 1, 4]])
})
