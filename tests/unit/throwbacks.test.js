const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Teams = load("data/Teams.js"), Throwbacks = load("data/Throwbacks.js")

// The first and the last year of a decade: "90s" is 1990 to 1999.
const START = { "70s": 1970, "80s": 1980, "90s": 1990, "2000s": 2000 }

test("every old logo is a team's, from the decade it's in", () => {
  for (const { abbrev, eras, file, primary, accent } of Throwbacks.KITS) {
    assert.ok(Teams.find(abbrev), abbrev)
    const [, from, to] = /^[A-Z]{3}_(\d{4})\d{4}-\d{4}(\d{4})$/.exec(file)
    for (const era of eras) {
      const middle = START[era] + 5
      assert.ok(from <= middle && middle < to, `${file} in the ${era}`)
    }
    for (const color of [primary, accent]) assert.match(color, /^#[0-9A-F]{6}$/, file)
  }
})

test("no team has two for the same decade", () => {
  const worn = Throwbacks.KITS.flatMap(({ abbrev, eras }) => eras.map(era => abbrev + " " + era))
  assert.equal(new Set(worn).size, worn.length)
})

test("what a team wears", () => {
  const { kit } = Throwbacks
  assert.deepEqual(["today", "2000s", "90s", "80s", "70s"].map(era => kit("CAR", era).file.slice(0, 3)),
    ["CAR", "CAR", "HFD", "HFD", "CAR"])
  assert.equal(kit("CAR", "today").file, "CAR")
  assert.equal(kit("CAR", "70s").primary, Teams.colors("CAR").primary, "not in the league yet")
  assert.equal(kit("VGK", "80s").file, "VGK")
  assert.equal(kit("XYZ", "90s").file, "")
  assert.ok(kit("XYZ", "90s").primary)
})

test("a team's choices are the ones that look different", () => {
  assert.deepEqual(["CAR", "BUF", "PIT", "VGK"].map(Throwbacks.choices), [
    ["today", "2000s", "90s", "80s"], ["today", "2000s", "90s"], ["today", "2000s", "90s", "80s", "70s"], ["today"]
  ])
})
