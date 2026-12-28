const test = require("node:test"), assert = require("node:assert/strict")
const Clean = require("../load").load("data/Clean.js")

test("JSON is an object, or null", () => {
  assert.deepEqual(Clean.parseJson('{"a":1}'), { a: 1 })
  for (const bad of ["", null, undefined, "not json", "{", "5", "null"]) assert.equal(Clean.parseJson(bad), null)
  assert.equal(Clean.parseJson('"' + "x".repeat(Clean.MAX_BYTES) + '"'), null)
})

test("identifiers are what they should be, or empty", () => {
  assert.equal(Clean.abbrev("car"), "CAR")
  assert.equal(Clean.id(2026020471), "2026020471")
  assert.equal(Clean.day("2026-12-26"), "2026-12-26")
  assert.equal(Clean.gameState("OVER"), "CRIT", "not final yet")
  for (const bad of ["<img src=x>", "../evil", "1; rm -rf /", null, undefined, {}]) {
    for (const check of [Clean.abbrev, Clean.id, Clean.day, Clean.gameState, Clean.periodTime]) {
      assert.equal(check(bad), "")
    }
  }
})

test("numbers are whole, positive and bounded", () => {
  assert.deepEqual([3, "4", 2.9, 500, -4, "<b>9</b>", NaN, Infinity, null].map(n => Clean.integer(n, 99)),
    [3, 4, 2, 99, 0, 0, 0, 0, 0])
})

test("text loses control characters and its excess", () => {
  assert.equal(Clean.text(" A\u0007ho\n", 40), "Aho")
  assert.equal(Clean.text("x".repeat(99), 40).length, 40)
  assert.equal(Clean.name({ default: "Aho", fi: "Aho" }), "Aho")
  assert.equal(Clean.name("Jarvis"), "Jarvis")
})

test("nor an object that can't be made into words", () => {
  assert.equal(Clean.parseJson('{"games":[{"id":{"toString" : 1}}]}'), null)
  assert.equal(Clean.parseJson('{"id":{"to\\u0053tring":1}}'), null)
  assert.equal(Clean.parseJson('{"id":{"\\u0076alue\\u004Ff":1}}'), null)
  assert.deepEqual(Clean.parseJson('{"title":"toString"}'), { title: "toString" })
})
