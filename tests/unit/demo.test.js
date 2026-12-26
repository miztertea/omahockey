const test = require("node:test"), assert = require("node:assert/strict")
const Demo = require("../load").load("lib/Demo.js")

test("every demo there is a name for can be played", () => {
  // These three have nothing made up in them, or aren't on the scorebug.
  for (const name of Demo.NAMES.filter(name => !["next", "playoffs", "off"].includes(name))) {
    assert.ok(Demo.story(name), name)
  }
  assert.equal(Demo.story("nope"), null)
})

test("in the short game, the goals add up to the score", () => {
  for (const { game } of Demo.story("game")) {
    for (const { abbrev, score } of [game.away, game.home]) {
      assert.equal(game.events.filter(event => event.kind === "goal" && event.team === abbrev).length, score)
    }
  }
})
