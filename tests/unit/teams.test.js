const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Teams = load("data/Teams.js"), Throwbacks = load("data/Throwbacks.js")

test("all 32 teams, eight to a division, each with colors", () => {
  assert.equal(new Set(Teams.TEAMS.map(team => team.abbrev)).size, 32)
  for (const division of Teams.DIVISIONS) {
    assert.equal(Teams.TEAMS.filter(team => team.division === division).length, 8, division)
  }
  for (const { abbrev, primary, accent } of Teams.TEAMS) {
    assert.match(primary, /^#[0-9A-F]{6}$/, abbrev)
    assert.match(accent, /^#[0-9A-F]{6}$/, abbrev)
  }
})

test("a team we've never heard of still gets colors", () => {
  assert.equal(Teams.find("XYZ"), null)
  assert.ok(Teams.colors("XYZ").primary)
})

test("nicknames", () => {
  assert.deepEqual(["DET", "CAR", "STL", "VGK", "XYZ"].map(Teams.nickname),
    ["Red Wings", "Canes", "Blues", "Golden Knights", "XYZ"])
})

test("text is readable on a team's color", () => {
  assert.equal(Teams.textOn("#FFB81C"), "#111111")
  assert.equal(Teams.textOn("#CE1126"), "#FFFFFF")
  for (const { abbrev } of Teams.TEAMS) {
    for (const era of Throwbacks.ERAS) {
      const { primary } = Throwbacks.kit(abbrev, era)
      assert.ok(Teams.contrast(Teams.textOn(primary), primary) >= 3, `${abbrev} in the ${era}`)
    }
  }
  assert.ok(Teams.isDark("#111111"))
  assert.ok(!Teams.isDark("#CE1126"))
})

test("a team's stripe stands out from its color, in white if it has only the one", () => {
  const trims = ["CAR", "PIT", "NYI"].map(abbrev => Teams.trim(Teams.find(abbrev)))
  assert.deepEqual(trims, ["#FFFFFF", "#FCB514", "#F47D30"])
  assert.ok(Teams.TEAMS.every(team => Teams.trim(team) !== team.primary))
})

test("no two teams share a color where they have to be told apart", () => {
  const { TEAMS, apart } = Teams, ice = ({ primary, accent }) => [primary, accent, "#2B2B2B"]
  const navy = apart(ice(Teams.find("CBJ")), Teams.find("WSH").primary)
  assert.equal(navy, "#CE1126", "both are navy")
  for (const away of TEAMS) {
    for (const home of TEAMS) {
      if (away !== home) assert.notEqual(apart(ice(away), home.primary), home.primary, away.abbrev + home.abbrev)
    }
  }
})

test("a team's mark shows on any theme, or it's the theme's own", () => {
  const mark = (abbrev, background) => Teams.mark(Teams.colors(abbrev), background, "#7AA2F7")
  assert.equal(Teams.contrast("#FFFFFF", "#000000"), 21)
  assert.deepEqual([mark("BOS", "#1A1B26"), mark("BOS", "#EFF1F5")], ["#FFB81C", "#7AA2F7"])
  assert.deepEqual([mark("TBL", "#1A1B26"), mark("TBL", "#EFF1F5")], ["#7AA2F7", "#002868"])
  assert.equal(mark("EDM", "#1A1B26"), "#FF4C00", "the second color if the first is lost")
})
