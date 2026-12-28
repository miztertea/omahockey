// The made-up league, see tests/league/serve.js.
const { test } = require("node:test"), assert = require("node:assert")
const { learn, rename, original } = require("../league/rename")

const people = [{ first: "Seth", last: "Jarvis" }, { first: "Sidney", last: "Crosby" }]
const row = (abbrev, divisionSequence, wins, losses, otLosses) => ({
  teamAbbrev: { default: abbrev }, divisionName: "Metropolitan", conferenceName: "Eastern", divisionSequence,
  wins, losses, otLosses, points: 2 * wins + otLosses, goalDifferential: 20
})
const standings = [row("CAR", 1, 28, 6, 3), row("NJD", 2, 27, 12, 0), row("PIT", 3, 15, 20, 3)]
learn(people, standings)
const ask = (body, recorded) => JSON.parse(rename(JSON.stringify(body), "", recorded))

test("nobody real is left in a text", () => {
  const { title } = ask({ title: "Seth Jarvis and the Hurricanes beat Crosby's Penguins in Carolina: NHL Stanley Cup" })
  assert.doesNotMatch(title, /Seth|Jarvis|Hurricanes|Crosby|Penguins|Carolina|NHL|Stanley/)
  assert.match(title, /Owls.*Rockets.*Omaha/)
})

test("a name is the same whole and short", () => {
  const seth = { firstName: { default: "Seth" }, lastName: { default: "Jarvis" } }
  const [whole, short] = ask([seth, { name: "S. Jarvis" }])
  assert.equal(short.name, `${whole.firstName.default[0]}. ${whole.lastName.default}`)
})

test("a record is another, and the same everywhere", () => {
  const moved = ask({ standings }).standings, [owls] = moved
  const { homeTeam } = ask({ homeTeam: { abbrev: "CAR", record: "28-6-3" } })
  assert.equal(homeTeam.record, [owls.wins, owls.losses, owls.otLosses].join("-"))
  assert.notEqual(homeTeam.record, "28-6-3")
  assert.equal(owls.wins + owls.losses + owls.otLosses, 37)
  assert.ok(moved.every(({ points }, i) => !i || points <= moved[i - 1].points))
})

test("a player's points are his goals and assists", () => {
  const { goals, assists, points, gamesPlayed } =
    ask({ playerId: 8478427, goals: 19, assists: 30, points: 49, gamesPlayed: 37 })
  assert.equal(points, goals + assists)
  assert.ok(goals !== 19 && assists !== 30 && gamesPlayed <= 37)
})

test("a final is another, but not the recorded one's", () => {
  const game = { id: 7, gameState: "OFF", awayTeam: { abbrev: "PIT", score: 2 }, homeTeam: { abbrev: "CAR", score: 8 } }
  const { awayTeam, homeTeam } = ask(game)
  assert.equal(homeTeam.score - awayTeam.score, 6)
  assert.equal(ask(game, 7).homeTeam.score, 8)
})

test("ours is asked for by the league's name", () => {
  assert.equal(original("/web/v1/roster/OMA/current"), "/web/v1/roster/CAR/current")
})
