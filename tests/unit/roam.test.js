const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Roam = load("lib/Roam.js")

// A wide switch on top, two rows of three under it, and a button off to the right.
const box = (x, y, width, height) => ({ x, y, width, height })
const ROWS = [20, 40].flatMap(y => [0, 35, 70].map(x => box(x, y, 30, 15)))
const BOXES = [box(0, 0, 100, 10), ...ROWS, box(120, 42, 20, 10)]
const LEFT = [-1, 0], RIGHT = [1, 0], UP = [0, -1], DOWN = [0, 1]
const go = (from, ...ways) => ways.reduce((at, way) => Roam.nearest(BOXES[at], BOXES, way), from)

test("an arrow goes to the nearest that way", () => {
  assert.deepEqual([go(1, RIGHT), go(1, RIGHT, RIGHT), go(5, LEFT), go(2, DOWN), go(5, UP)], [2, 3, 4, 5, 2])
  assert.equal(go(6, RIGHT), 7)
  assert.equal(go(7, LEFT), 6)
  assert.deepEqual([go(3, UP), go(0, DOWN)], [0, 2], "from the middle of a wide one")
})

test("into a row for its button, and back out", () => {
  const boxes = [box(0, 0, 100, 20), box(80, 5, 10, 10), box(0, 25, 100, 20), box(80, 30, 10, 10)]
  const to = (from, way) => Roam.nearest(boxes[from], boxes, way)
  assert.deepEqual([to(0, RIGHT), to(1, LEFT), to(0, LEFT), to(1, RIGHT)], [1, 0, -1, -1])
  assert.deepEqual([to(0, DOWN), to(2, UP), to(1, UP)], [2, 0, -1])
})

test("and nowhere if there's nothing there", () => {
  assert.deepEqual([go(0, UP), go(1, LEFT), go(7, RIGHT), go(4, DOWN)], [-1, -1, -1, -1])
})
