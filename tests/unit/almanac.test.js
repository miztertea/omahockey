// Players and teams: what the files beside Almanac.qml make of the league's
// answers.
const { test } = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Clubs = load("data/Clubs.js"), Lineups = load("data/Lineups.js"), Meetings = load("data/Meetings.js")
const Milestones = load("data/Milestones.js"), Players = load("data/Players.js"), Teams = load("data/Teams.js")

const json = JSON.stringify, named = name => ({ default: name })
const MUG = "https://assets.nhle.com/mugs/nhl/20262027/CAR/8475791.png"
const HALL = 8475791, AHO = 8478427, KOCHETKOV = 8481611

const row = (playerId, lastName, milestone, milestoneAmount, counts, gameTypeId = 2) =>
  ({ playerId, lastName, milestone, milestoneAmount, gameTypeId, teamAbbrev: "CAR", ...counts })
const list = Milestones.parse(json({ data: [
  row(HALL, "Hall", "Assists", 500, { assists: 499 }), row(AHO, "Aho", "Points", 100, { points: 97 }, 3),
  row(AHO, "Aho", "Goals", 330, { goals: 327 }), row(AHO, "Aho", "Games Played", 800, { gamesPlayed: 792 }), null
] }), json({ data: [row(KOCHETKOV, "Kochetkov", "Minutes Played", 9000, { toiMinutes: 8990 })] }))

test("who is close to a round number, season and playoffs apart", () => {
  assert.equal(list.length, 4, "minutes are nothing to celebrate")
  const near = (id, team = "CAR") => Milestones.near(list, id, team).map(m => [m.who, m.kind, m.target - m.now])
  assert.deepEqual(near("2026020623"), [["Hall", "assists", 1], ["Aho", "goals", 3]])
  assert.deepEqual(near("2026030111"), [["Aho", "points", 3]])
  assert.deepEqual([near("2026010001"), near("2026020623", "TBL")], [[], []])
  assert.equal(Milestones.near(list, "2026020623", "CAR")[0].photo, MUG)
  assert.equal(Milestones.parse("", json({ data: [] })), null)
})

test("a round number is reached once, and only counted from before the game", () => {
  const start = Date.parse("2026-12-28T00:00:00Z"), HOUR = 3600000
  const goal = (player, ...assists) => ({ kind: "goal", player, assists: assists.map(player => ({ player })) })
  const reading = (...events) => ({ id: "2026020623", start, events })
  const before = reading(goal(String(AHO))), after = reading(goal(String(AHO)), goal(String(AHO), String(HALL)))
  const reached = (at, ...readings) => Milestones.reached(list, at, ...readings).map(m => m.who)
  assert.deepEqual(reached(start - HOUR, before, after), ["Hall"])
  assert.deepEqual(reached(start - HOUR, after, after), [])
  assert.deepEqual([reached(start + HOUR, before, after), reached(start - 20 * HOUR, before, after)], [[], []])
})

test("lineups from the writers' story, with the roster's numbers and pictures", () => {
  const section = (away, home, lines) => `## **${away} (1-2-3) at ${home} (3-2-1)**\n\n${lines.join("\n\n")}\n`
  const lineup = team => [
    `**${team} projected lineup**`, "[Taylor Hall](https://example.invalid) -- Jesper Fast -- A B",
    "Jaccob Slavin -- Jalen Chatfield", "Pyotr Kochetkov", "***Scratched:** Juuso Valimaki*", "***Injured:** None*"
  ]
  const story = json({ parts: [null, { type: "external", content: {} },
    { type: "markdown", content: section("KINGS", "SHARKS", [...lineup("Kings"), ...lineup("Sharks")]) },
    { type: "markdown", content: section("LIGHTNING", "HURRICANES",
      [...lineup("Lightning"), ...lineup("Hurricanes"), "**Status report**", "Hall -- is -- fine"]) }] })
  const home = json({ forwards: [{
    id: HALL, headshot: MUG, firstName: named("Taylor"), lastName: named("Häll"), sweaterNumber: 71, positionCode: "L"
  }] })
  const parse = (away, abbrev) =>
    Lineups.parse(story, { away: { abbrev: away }, home: { abbrev } }, { away: "", home })
  const { forwards, defense, goalies, scratched, injured } = parse("TBL", "CAR").home
  assert.deepEqual(forwards[0].map(p => [p.who, p.number, p.photo]),
    [["Häll", "71", MUG], ["Fast", "", ""], ["B", "", ""]])
  assert.deepEqual([forwards.length, defense.length, goalies.map(p => p.who), scratched, injured],
    [1, 1, ["Kochetkov"], "Juuso Valimaki", ""])
  assert.equal(parse("PIT", "CAR"), null, "another night's game")
  assert.equal(Lineups.storyFor("2099020001"), "nhl-lineup-projections-2099-00-season")
})

test("every meeting, by who won", () => {
  const data = [{ gameTypeId: 2, totalWins: 67, totalLosses: 62, totalOtLosses: 13, totalTies: 10 }]
  assert.deepEqual(Meetings.parse(json({ data })), { season: { away: 75, home: 67, part: 75 / 142 }, playoffs: null })
})

test("a skater and a goalie, each by their own numbers", () => {
  const totals = { gamesPlayed: 36, goals: 19, points: 48, plusMinus: -3, wins: 18, savePctg: 0.913 }
  const player = (position, more) => json({
    playerId: AHO, position, firstName: named("Sebastian"), lastName: named("Aho"),
    headshot: "https://example.invalid/a.png", birthDate: "1997-07-26", birthCity: named("Rauma"), birthCountry: "FIN",
    featuredStats: { regularSeason: { subSeason: totals } }, careerTotals: { regularSeason: totals }, ...more
  })
  const speedMax = { imperial: 22.7, metric: 36.5, percentile: 0.79 }
  const edge = json({ skatingSpeed: { speedMax }, topShotSpeed: {} })
  const draftDetails = { year: 2015, round: 2, overallPick: 35, teamAbbrev: "CAR" }
  const skater = Players.parse(player("C", { draftDetails }), edge, "")
  assert.deepEqual([skater.photo, skater.from, skater.draft.overall, skater.awards], ["", "Rauma, FIN", 35, []])
  assert.deepEqual(skater.lines.map(line => [line.key, line.points, line.plusMinus]),
    [["season", 48, -3], ["career", 48, -3]])
  assert.deepEqual(skater.tracked, [{ key: "speed", part: 0.79, imperial: 22.7, metric: 36.5, value: 0 }])

  const zones = json({ shotLocationSummary: [{ locationCode: "high", savePctg: 0.831, savePctgPercentile: 0.83 },
    { locationCode: "long", savePctg: 1, savePctgPercentile: 1 }] })
  const last = [{ gameDate: "2026-12-18", opponentAbbrev: "COL", shotsAgainst: 35, goalsAgainst: 3, decision: "W" }]
  const goalie = Players.parse(player("G", { last5Games: last }), "", zones)
  assert.ok(goalie.columns.includes("saved") && !goalie.columns.includes("goals"))
  assert.deepEqual(goalie.tracked.map(({ key, value }) => [key, value]), [["savedHigh", 0.831], ["savedLong", 1]])
  assert.deepEqual([goalie.recent[0].saves, goalie.recent[0].shots, goalie.recent[0].decision], [32, 35, "W"])
  assert.equal(Players.parse("<html>", "", ""), null)
})

test("a team: the roster by who has done most, and only links and pictures that are the league's", () => {
  const p = (id, name, positionCode) => ({ id, firstName: named("A"), lastName: named(name), positionCode })
  const forwards = [p(HALL, "Hall", "L"), p(AHO, "Aho", "C")], goalies = [p(KOCHETKOV, "Kochetkov", "G")]
  const roster = json({ forwards, goalies })
  const stats = json({ skaters: [
    { playerId: AHO, goals: 19, assists: 29 }, { playerId: HALL, goals: 5, assists: 14 }
  ] })
  const edge = json({ shotSpeed: { topShotSpeed: {
    imperial: 98.07, metric: 157.8, rank: 16, overlay: { player: { lastName: named("Nikishin") } }
  } } })
  const stories = json({ items: [
    { slug: "canes-win", headline: "Canes <b>win</b>", summary: "One.\nTwo.",
      thumbnail: { templateUrl: "https://example.invalid/{formatInstructions}/a" } }, { slug: "../../x", title: "No" }
  ] })
  const html = `<ul><li>2 &ndash;&nbsp;Glen Wesley (1994-08)</li>\r\n
    <li>17 &ndash; Rod Brind&rsquo;Amour (2000-10) &nbsp;</li>
    <li>32 &ndash; In Honor of Fans</li><li>8 &ndash; T. Sel&auml;nne (1992)*</li><li>* <em>With the WHA</em></li>
    <li>None</li></ul><p>Honored</p><ul><li>9 &ndash; Gordie Howe (1977-80)*</li></ul>`
  const team = Clubs.parse(roster, stats, edge, stories, json({ data: [{ retiredNumbersSummary: html }] }))
  assert.deepEqual(team.roster.map(({ who, goals }) => [who, goals]), [["Aho", 19], ["Hall", 5], ["Kochetkov", 0]])
  assert.deepEqual(team.tracked.map(({ key, rank, who }) => [key, rank, who]), [["shot", 16, "Nikishin"]])
  assert.deepEqual(team.news.map(({ link, summary, picture }) => [link, summary, picture]),
    [["https://www.nhl.com/news/canes-win", "One. Two.", ""]])
  assert.deepEqual(team.retired.map(({ number, who }) => [number, who]),
    [["2", "Glen Wesley"], ["17", "Rod Brind’Amour"], ["32", "In Honor of Fans"], ["8", "T. Selänne"]])
  assert.equal(Clubs.parse("", "", "", "", ""), null)
})

test("every team has the league's number for it", () => {
  assert.equal(new Set(Teams.TEAMS.map(({ id }) => id).filter(id => id > 0)).size, 32)
})
