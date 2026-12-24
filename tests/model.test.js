// node tests/model.test.js
const fs = require("fs"), vm = require("vm"), path = require("path"), assert = require("assert")
const src = fs.readFileSync(path.join(__dirname, "..", "Model.js"), "utf8").replace(".pragma library", "")
const M = {}; vm.createContext(M); vm.runInContext(src, M)

const landing = (o) => JSON.stringify(Object.assign({
  id: 2026020471, gameState: "LIVE", startTimeUTC: "2026-12-06T00:00:00Z",
  awayTeam: { abbrev: "TOR", score: 2, sog: 15 }, homeTeam: { abbrev: "CAR", score: 2, sog: 30 },
  periodDescriptor: { number: 2, periodType: "REG", maxRegulationPeriods: 3 },
  clock: { secondsRemaining: 799, running: false, inIntermission: true }, situation: null
}, o))

let g = M.parseLanding(landing({}))
assert.equal(g.id, "2026020471"); assert.equal(g.home.sog, 30); assert.equal(g.intermission, true)
assert.equal(M.periodKey(g), "period.2")
assert.equal(M.mmss(799), "13:19"); assert.equal(M.mmss(5.2), "0:06")

// Power play for home
g = M.parseLanding(landing({ situation: { situationCode: "1451", secondsRemaining: 78,
  homeTeam: { abbrev: "CAR", situationDescriptions: ["PP"] }, awayTeam: { abbrev: "TOR" } } }))
assert.deepEqual([g.situation.side, g.situation.kind, g.situation.strength, g.situation.seconds], ["home", "PP", "5v4", 78])
// Away PP from code alone
g = M.parseLanding(landing({ situation: { situationCode: "1541" } }))
assert.deepEqual([g.situation.side, g.situation.abbrev, g.situation.strength], ["away", "TOR", "5v4"])
// 4v4 shows a neutral tab, 5v5 and 3v3 none
assert.equal(M.parseLanding(landing({ situation: { situationCode: "1441" } })).situation.kind, "")
assert.equal(M.parseLanding(landing({ situation: { situationCode: "1551" } })).situation, null)
assert.equal(M.parseLanding(landing({ situation: { situationCode: "1331" } })).situation, null)
// Empty net: away pulled its goalie
g = M.parseLanding(landing({ situation: { situationCode: "0651" } }))
assert.deepEqual([g.situation.side, g.situation.kind, g.situation.strength], ["away", "EN", "6v5"])

// OT naming
assert.equal(M.periodKey(M.parseLanding(landing({ periodDescriptor: { number: 4, periodType: "OT", maxRegulationPeriods: 3 } }))), "period.ot")
assert.equal(M.periodKey(M.parseLanding(landing({ periodDescriptor: { number: 5, periodType: "OT", maxRegulationPeriods: 3 } }))), "period.otN")

// Untrusted / markup-shaped input is rejected or neutralized
assert.equal(M.parseLanding(landing({ awayTeam: { abbrev: '<img src="https://example.invalid/t">', score: 1 } })), null)
assert.equal(M.parseLanding(landing({ id: "1; rm -rf /" })), null)
g = M.parseLanding(landing({ awayTeam: { abbrev: "TOR", score: "<b>9</b>", sog: -4 }, situation: { situationCode: "<i>" } }))
assert.equal(g.away.score, 0); assert.equal(g.away.sog, 0); assert.equal(g.situation, null)
assert.equal(M.parseLanding("not json"), null)
assert.equal(M.parseLanding("x".repeat(M.MAX_BYTES + 1)), null)
assert.equal(M.logoUrl("../evil"), "")
assert.equal(M.logoUrl("car"), "https://assets.nhle.com/logos/nhl/svg/CAR_dark.svg")

// Schedule selection
const now = Date.parse("2026-12-05T23:50:00Z")
const sched = JSON.stringify({ games: [
  { id: 1000001, startTimeUTC: "2026-12-03T00:00:00Z", gameState: "OFF", awayTeam: { abbrev: "CAR", score: 3 }, homeTeam: { abbrev: "BOS", score: 1 } },
  { id: 1000002, startTimeUTC: "2026-12-06T00:00:00Z", gameState: "FUT", awayTeam: { abbrev: "TOR" }, homeTeam: { abbrev: "CAR" } },
  { id: 1000003, startTimeUTC: "2026-12-09T00:00:00Z", gameState: "FUT", awayTeam: { abbrev: "NYR" }, homeTeam: { abbrev: "CAR" } },
  { id: "bad", startTimeUTC: "x", awayTeam: { abbrev: "<x>" }, homeTeam: {} }
] })
const games = M.parseSchedule(sched)
assert.equal(games.length, 3)
assert.equal(M.activeGame(games, now).id, "1000002")
assert.equal(M.activeGame(games, Date.parse("2026-12-05T12:00:00Z")), null)
assert.deepEqual(M.upcoming(games, now, 3).map(x => x.id), ["1000002", "1000003"])
assert.equal(M.recentFinal(games, now), null)
assert.equal(M.textOn("#FFB81C"), "#111111"); assert.equal(M.textOn("#CE1126"), "#FFFFFF")
console.log("ok")
const st = M.parseStandings(JSON.stringify({ standings: [
  { teamAbbrev: { default: "CAR" }, wins: 22, losses: 4, otLosses: 3 },
  { teamAbbrev: { default: "<img src=x>" }, wins: 1, losses: 1, otLosses: 1 },
  { teamAbbrev: { default: "NYR" }, wins: "<b>", losses: 12, otLosses: 2 }
] }))
assert.deepEqual(JSON.parse(JSON.stringify(st)), { CAR: "22-4-3", NYR: "0-12-2" })
assert.equal(M.parseStandings("nope"), null)
console.log("standings ok")

// ---- play-by-play: events, delayed penalties, pulled goalies ----------
{
  const P = (i, t, kind, code, det, per) => ({ eventId: i, sortOrder: i, timeInPeriod: t, typeDescKey: kind,
    situationCode: code, periodDescriptor: { number: per || 1, periodType: "REG" }, details: det || {} })
  const pbp = (plays) => JSON.stringify({
    id: 2026020999, gameState: "LIVE", startTimeUTC: "2026-12-15T00:00:00Z",
    awayTeam: { id: 6, abbrev: "BOS", score: 1, sog: 10 }, homeTeam: { id: 12, abbrev: "CAR", score: 1, sog: 12 },
    periodDescriptor: { number: 1, periodType: "REG", maxRegulationPeriods: 3 },
    clock: { secondsRemaining: 600, running: true, inIntermission: false }, summary: {},
    rosterSpots: [{ playerId: 8478427, lastName: { default: "Aho" } }, { playerId: 8480830, lastName: { default: "Svechnikov" } },
      { playerId: 8470001, lastName: { default: "Marchand" } }, { playerId: 8470002, lastName: { default: "Lucic" } },
      { playerId: 8470003, lastName: { default: "Martinook" } }],
    plays
  })
  const base = [
    P(1, "01:00", "faceoff", "1551"),
    P(2, "02:00", "goal", "1551", { eventOwnerTeamId: 12, scoringPlayerId: 8478427, awayScore: 0, homeScore: 1 }),
    P(3, "03:00", "penalty", "1551", { eventOwnerTeamId: 12, typeCode: "MIN", duration: 2, descKey: "high-sticking", committedByPlayerId: 8480830 }),
    P(4, "04:00", "goal", "1541", { eventOwnerTeamId: 12, scoringPlayerId: 8478427, awayScore: 0, homeScore: 2 }),  // CAR short a man
    P(5, "05:00", "penalty", "1551", { eventOwnerTeamId: 6, typeCode: "MAJ", duration: 5, descKey: "fighting", committedByPlayerId: 8470002 }),
    P(6, "05:00", "penalty", "1551", { eventOwnerTeamId: 12, typeCode: "MAJ", duration: 5, descKey: "fighting", committedByPlayerId: 8470003 }),
    P(7, "06:00", "penalty", "1551", { eventOwnerTeamId: 6, typeCode: "MIN", duration: 2, descKey: "roughing", committedByPlayerId: 8470001 }),
    P(8, "06:00", "penalty", "1551", { eventOwnerTeamId: 12, typeCode: "MIN", duration: 2, descKey: "roughing", committedByPlayerId: 8480830 }),
    P(9, "07:00", "penalty", "1551", { eventOwnerTeamId: 12, typeCode: "MIS", duration: 10, descKey: "misconduct", committedByPlayerId: 8480830 }),
    P(10, "08:00", "faceoff", "1551")
  ]
  let g = M.parseLanding(pbp(base))
  const ev = g.events.map(e => [e.time, e.team, e.who, e.what, e.mins || ""].join("|"))
  assert.deepEqual(ev, ["02:00|CAR|Aho|Goal|", "03:00|CAR|Svechnikov|High-Sticking|2", "04:00|CAR|Aho|Short-Handed Goal|",
    "05:00|BOS|Lucic|Fighting|5", "05:00|CAR|Martinook|Fighting|5"])   // fights kept, offsetting roughing and misconduct dropped
  assert.equal(g.situation, null)

  // Arm up against BOS: CAR gets the tab, then shows 6v5 once the pull is on a play.
  g = M.parseLanding(pbp(base.concat([P(11, "09:00", "delayed-penalty", "1551", { eventOwnerTeamId: 6 })])))
  assert.equal(g.situation.kind, "DP"); assert.equal(g.situation.abbrev, "CAR"); assert.equal(g.situation.strength, "")
  g = M.parseLanding(pbp(base.concat([P(11, "09:00", "delayed-penalty", "1551", { eventOwnerTeamId: 6 }),
    P(12, "09:20", "shot-on-goal", "1560", { eventOwnerTeamId: 12 })])))
  assert.equal(g.situation.kind, "DP"); assert.equal(g.situation.strength, "6v5")
  // Whistle: the delayed penalty is over and the goalie is back.
  g = M.parseLanding(pbp(base.concat([P(11, "09:00", "delayed-penalty", "1551", { eventOwnerTeamId: 6 }),
    P(12, "09:20", "shot-on-goal", "1560", { eventOwnerTeamId: 12 }),
    P(13, "09:21", "penalty", "1560", { eventOwnerTeamId: 6, typeCode: "MIN", duration: 2, descKey: "tripping", committedByPlayerId: 8470001 })])))
  assert.equal(g.situation, null)
  // Late-game pull at even strength: empty-net tab for the side with six.
  g = M.parseLanding(pbp(base.concat([P(11, "18:30", "shot-on-goal", "0651", { eventOwnerTeamId: 6 })])))
  assert.equal(g.situation.kind, "EN"); assert.equal(g.situation.abbrev, "BOS"); assert.equal(g.situation.strength, "6v5")
  // A goal into that empty net is tagged ENG.
  g = M.parseLanding(pbp(base.concat([P(11, "19:00", "goal", "0651", { eventOwnerTeamId: 12, scoringPlayerId: 8478427, awayScore: 0, homeScore: 3 })])))
  assert.equal(g.events[g.events.length - 1].what, "Empty-Net Goal")
  // Rulebook names and title case, including keys the table doesn't know yet.
  assert.equal(M.infraction("interference-goalkeeper"), "Goaltender Interference")
  assert.equal(M.infraction("too-many-men-on-the-ice"), "Too Many Men on the Ice")
  assert.equal(M.infraction("some-new-thing"), "Some New Thing")
  console.log("play-by-play ok")
}

// ---- overtime and shootout ----------------------------------------------
{
  assert.equal(M.periodKey({ period: 4, periodType: "OT", maxRegulation: 3 }), "period.ot")
  assert.equal(M.periodKey({ period: 5, periodType: "OT", maxRegulation: 3 }), "period.otN")   // playoff 2OT
  assert.equal(M.periodKey({ period: 5, periodType: "SO", maxRegulation: 3 }), "period.so")
  const P = (i, kind, owner, per, type, code) => ({ eventId: i, sortOrder: i, timeInPeriod: "00:00", typeDescKey: kind,
    situationCode: code, periodDescriptor: { number: per, periodType: type }, details: owner ? { eventOwnerTeamId: owner } : {} })
  const so = JSON.stringify({
    id: 2026020163, gameState: "LIVE", startTimeUTC: "2026-10-23T00:00:00Z",
    awayTeam: { id: 12, abbrev: "CAR", score: 5, sog: 30 }, homeTeam: { id: 22, abbrev: "EDM", score: 5, sog: 31 },
    periodDescriptor: { number: 5, periodType: "SO", maxRegulationPeriods: 3 },
    clock: { secondsRemaining: 0, running: false, inIntermission: false }, rosterSpots: [],
    plays: [P(1, "faceoff", 22, 4, "OT", "1331"), P(2, "period-end", 0, 4, "OT", "1331"),
      P(3, "period-start", 0, 5, "SO", "1010"), P(4, "shot-on-goal", 22, 5, "SO", "1010"),
      P(5, "shot-on-goal", 12, 5, "SO", "0101"), P(6, "goal", 22, 5, "SO", "1010"), P(7, "missed-shot", 12, 5, "SO", "0101")]
  })
  const g = M.parseLanding(so)
  assert.deepEqual(Array.from(g.shootout.away), [false, false]); assert.deepEqual(Array.from(g.shootout.home), [false, true])
  assert.equal(M.soGoals(g.shootout.home), 1)
  assert.equal(g.situation, null)            // 3v3 is normal; shootout codes aren't on-ice situations
  assert.equal(g.events.length, 0)           // shootout goals aren't game goals
  console.log("overtime/shootout ok")
}
