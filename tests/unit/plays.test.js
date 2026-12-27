const test = require("node:test"), assert = require("node:assert/strict")
const { load, strings } = require("../load")
const { called } = load("data/Plays.js"), Format = load("lib/Format.js")

const teams = { away: { id: 1, abbrev: "PIT" }, home: { id: 2, abbrev: "CAR" } }
const players = { 8000001: { who: "Crosby" }, 8000002: { who: "Aho" }, 8000003: { who: "Slavin" } }
const [CROSBY, AHO, SLAVIN] = Object.keys(players)

let made = 0
const play = (typeDescKey, details, more) => ({
  eventId: ++made, sortOrder: made, typeDescKey, timeInPeriod: "05:10", situationCode: "1551",
  periodDescriptor: { number: 2, periodType: "REG" }, details, ...more
})
const read = (...plays) => called(plays, players, teams, 3)
const say = (...args) => Format.play(read(play(...args))[0], strings)

test("each play in words", () => {
  assert.deepEqual(say("faceoff", { eventOwnerTeamId: 2, winningPlayerId: AHO, losingPlayerId: CROSBY }),
    ["Faceoff won by CAR", "Aho over Crosby"])
  assert.deepEqual(say("hit", { eventOwnerTeamId: 2, hittingPlayerId: SLAVIN, hitteePlayerId: CROSBY }),
    ["Hit by Slavin", "On Crosby"])
  assert.deepEqual(say("missed-shot", { eventOwnerTeamId: 2, shootingPlayerId: AHO, reason: "hit-left-post" }),
    ["Aho misses", "Off the post"])
  assert.deepEqual(say("goal", { eventOwnerTeamId: 2, scoringPlayerId: AHO, assist1PlayerId: SLAVIN, awayScore: 1,
    homeScore: 2 }), ["Goal! Aho", "From Slavin · PIT 1–2 CAR"])
  assert.deepEqual(say("penalty", { eventOwnerTeamId: 2, committedByPlayerId: SLAVIN, descKey: "hooking", duration: 2,
    typeCode: "MIN" }), ["Penalty on Slavin", "Hooking · 2 MIN"])
  assert.deepEqual(say("penalty", { eventOwnerTeamId: 2, descKey: "too-many-men-on-the-ice", duration: 2 })[0],
    "Penalty on CAR", "nobody's in particular")
  assert.deepEqual(say("period-end"), ["End of the 2nd", ""])
})

test("a shootout's goal doesn't change the score", () => {
  const goal = { eventOwnerTeamId: 2, scoringPlayerId: AHO, awayScore: 2, homeScore: 2 }
  assert.deepEqual(say("goal", goal, { periodDescriptor: { number: 5, periodType: "SO" } }), ["Goal! Aho", ""])
})

test("a block is the other team's, or a teammate's in the way", () => {
  const shot = { eventOwnerTeamId: 1, shootingPlayerId: CROSBY, blockingPlayerId: SLAVIN }
  const [mate, block] = read(play("blocked-shot", { ...shot, reason: "blocked" }),
    play("blocked-shot", { ...shot, reason: "teammate-blocked" }))
  assert.deepEqual([block.team, mate.team], ["CAR", "PIT"])
})

test("why it stopped, unless the save says it", () => {
  const stop = (reason, secondaryReason) => read(play("stoppage", { reason, secondaryReason }))
    .map(call => Format.play(call, strings))[0]
  assert.deepEqual(stop("icing", "tv-timeout"), ["Icing", "TV timeout"])
  assert.deepEqual(stop("tv-timeout", "tv-timeout"), ["TV timeout", ""])
  assert.deepEqual(stop("goalie-stopped-after-sog", "home-timeout"), ["Timeout", ""])
  assert.equal(stop("goalie-stopped-after-sog"), undefined)
  assert.deepEqual(stop("something-new"), ["Play stopped", ""])
})

test("newest first, and a corrected one is still the same one", () => {
  const shot = play("missed-shot", { eventOwnerTeamId: 2, shootingPlayerId: AHO }), later = play("period-end")
  const goal = { ...shot, typeDescKey: "goal", details: { eventOwnerTeamId: 2, scoringPlayerId: AHO } }
  assert.deepEqual(read(shot, later).map(({ id }) => id), [later.eventId, shot.eventId])
  assert.deepEqual(read(later, goal).map(({ id }) => id), [later.eventId, shot.eventId])
})

test("no turnovers, and no nonsense", () => {
  assert.deepEqual(read(play("giveaway", { eventOwnerTeamId: 2 }), play("hit", { eventOwnerTeamId: 9 }),
    play("hit", null), play("stoppage", null, { timeInPeriod: "<b>" }), play("toString")), [])
})
