const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Details = load("data/Details.js"), Game = load("data/Game.js"), Demo = load("lib/Demo.js")
const Shots = load("data/Shots.js")

const parse = (landing, rail) => Details.parse(JSON.stringify({ id: 2026020606, ...landing }), JSON.stringify(rail))
const MUGS = "https://assets.nhle.com/mugs/nhl/20262027/CAR/8478427.png"

test("nothing without a game, and a game without the rest", () => {
  assert.equal(Details.parse("not json", "{}"), null)
  const { id, clips, stars, stats, series } = Details.parse('{"id":2026020606}', "")
  assert.deepEqual([id, clips, stars, stats, series], ["2026020606", {}, [], [], []])
})

test("a goal's clip is found from the play-by-play's side", () => {
  const goal = (highlightClip, timeInPeriod) => ({ highlightClip, timeInPeriod, teamAbbrev: { default: "CAR" } })
  const goals = [goal(6410207922112, "17:54"), goal("6410207922112&x=1", "18:00"), goal(undefined, "19:00")]
  const { clips } = parse({ summary: { scoring: [{ periodDescriptor: { number: 1 }, goals }, null] } })
  assert.deepEqual(clips, { "1 17:54 CAR": "6410207922112" }, "and only a number is a clip")
  assert.ok(clips[Details.goalKey({ period: 1, time: "17:54", team: "CAR" })])
})

test("the stars, with pictures only from the league", () => {
  const star = headshot => ({ name: { default: "S. Aho" }, teamAbbrev: "CAR", position: "C", goals: 1, headshot })
  const { stars } = parse({ summary: { threeStars: [star(MUGS), star("https://example.invalid/t.png"), {}] } })
  assert.deepEqual(stars.map(({ who, photo, goals, assists }) => [who, photo, goals, assists]),
    [["Aho", MUGS, 1, 0], ["Aho", "", 1, 0]])
})

test("the numbers, in our order, without the odd ones", () => {
  const row = (category, awayValue, homeValue) => ({ category, awayValue, homeValue })
  const { stats } = parse({}, { teamGameStats: [row("hits", 0, 0), row("powerPlay", "0/1", "<b>"),
    row("sog", 5, 15), row("pim", "4", 2), row("shiny", 1, 2)] })
  assert.deepEqual(stats, [{ key: "sog", away: 5, home: 15, part: 0.25 }, { key: "hits", away: 0, home: 0, part: -1 }])
})

test("successes compare by how often, not how many", () => {
  const row = (awayValue, homeValue) =>
    parse({}, { teamGameStats: [{ category: "powerPlay", awayValue, homeValue }] }).stats[0]
  assert.deepEqual(row("1/1", "1/4"), { key: "powerPlay", away: "1/1", home: "1/4", part: 0.8 })
  assert.equal(row("0/0", "0/3").part, -1)
})

test("the preview: the busiest goalie first, form the oldest first, and ranks", () => {
  const goalie = (name, gamesPlayed) => ({ lastName: { default: name }, record: "9-4-2", gamesPlayed })
  const leader = name => ({ name: { default: name }, value: 6 })
  const team = { goalsForPerGamePlayed: 3, goalsForPerGamePlayedRank: 1 }
  const { goalies, hot, form, season } = parse({ matchup: {
    goalieComparison: { homeTeam: { leaders: [goalie("Bussi", 15), goalie("Kochetkov", 21), {}] } },
    skaterComparison: { leaders: [
      { category: "points", awayLeader: leader("N. Kucherov"), homeLeader: leader("S. Aho") },
      { category: "goals", awayLeader: leader("J. Guentzel") }] }
  } }, {
    last10Record: { homeTeam: { pastGameResults: ["L", "OTW", "SOL", "<b>"].map(gameResult => ({ gameResult })) } },
    teamSeasonStats: { awayTeam: team, homeTeam: { ...team, goalsForPerGamePlayed: 1, goalsForPerGamePlayedRank: 9 } }
  })
  assert.deepEqual([goalies.home.map(g => g.who), goalies.away], [["Kochetkov", "Bussi"], []])
  assert.deepEqual(hot.map(({ key, away, home }) => [key, away.who, home.who]), [["points", "Kucherov", "Aho"]])
  assert.deepEqual(form.home, ["O", "W", "L"])
  assert.deepEqual(season, [{ key: "goalsForPerGamePlayed", away: 3, home: 1, part: 0.75, ranks: [1, 9] }])
})

test("the season so far, without this one", () => {
  const met = (id, gameState, away, home) => ({
    id, gameState, gameDate: "2026-11-25",
    awayTeam: { abbrev: "CAR", score: away }, homeTeam: { abbrev: "TBL", score: home }
  })
  const { series } = parse({}, { seasonSeries: [met(2026020300, "OFF", 3, 1), met(2026020400, "OFF", 1, 2),
    met(2026020606, "LIVE", 1, 0), met(2026020900, "FUT")] })
  assert.deepEqual([series.length, Details.won(series, "CAR"), Details.won(series, "TBL")], [2, 1, 1])
})

test("where it happened, and who stopped it", () => {
  const KOCHETKOV = 8481611, SILOVS = 8481668, SODERBLOM = 8481725, BUSSI = 8483548
  const play = (typeDescKey, team, x, y, details, more) => ({
    typeDescKey, periodDescriptor: { number: 1, periodType: "REG" }, homeTeamDefendingSide: "right",
    details: {
      eventOwnerTeamId: team, xCoord: x, yCoord: y, goalieInNetId: team === 12 ? SILOVS : KOCHETKOV, ...details
    },
    ...more
  })
  const { marks, goalies, best } = Game.parsePlayByPlay(JSON.stringify({
    id: 2026020606, gameState: "LIVE", awayTeam: { id: 5, abbrev: "PIT" }, homeTeam: { id: 12, abbrev: "CAR" },
    rosterSpots: [{ playerId: KOCHETKOV, lastName: { default: "Kochetkov" } },
      { playerId: BUSSI, lastName: { default: "Bussi" } },
      { playerId: SILOVS, lastName: { default: "Silovs" } },
      { playerId: SODERBLOM, lastName: { default: "Soderblom" } }],
    plays: [play("shot-on-goal", 5, null, null, { goalieInNetId: BUSSI }), play("shot-on-goal", 12, -80, 5),
      play("goal", 5, 70, -14, { scoringPlayerId: SODERBLOM }),
      play("hit", 12, 10, 10, {}, { homeTeamDefendingSide: "left" }),
      play("shot-on-goal", 5, "70", 0), play("missed-shot", 12, 5000, 0), play("faceoff", 12, 0, 0),
      play("goal", 12, -80, 0, {}, { periodDescriptor: { number: 5, periodType: "SO" } })]
  }))
  assert.deepEqual(marks.map(({ kind, side, x, y }) => [kind, side, x, y]),
    [["shot", "home", 80, -5], ["goal", "away", -70, 14], ["hit", "home", 10, 10]], "the home team shoots right")
  assert.deepEqual(marks.map(mark => mark.turned), [true, true, false], "but didn't always")
  assert.deepEqual(marks.map(({ feet }) => feet).slice(0, 2), [10, 24], "from the net they shoot at")
  const { tries, onNet, close } = Shots.shooting(marks, "home")
  assert.deepEqual([tries, onNet, close, Shots.shooting([], "home").feet], [1, 1, 1, -1], "a hit isn't a shot")
  const lines = side => goalies[side].map(({ who, saves, shots }) => [who, saves, shots])
  assert.deepEqual(lines("away"), [["Silovs", 1, 1]], "a shootout doesn't count")
  assert.deepEqual(lines("home"), [["Bussi", 1, 1], ["Kochetkov", 1, 2]], "in the order they came in")
  assert.deepEqual([best.away.who, best.away.goals, best.away.shots, best.home], ["Soderblom", 1, 1, null])
})

test("the demo's game has what a real one has", () => {
  const keys = value => Object.keys(value).sort()
  assert.deepEqual(keys(Demo.details()), keys(parse({}, {})))
  const { marks, home, away } = Demo.game("live")
  const on = (side, ...kinds) => marks.filter(mark => mark.side === side && kinds.includes(mark.kind)).length
  assert.deepEqual([on("home", "goal", "shot"), on("home", "goal")], [home.shots, home.score])
  assert.deepEqual([on("away", "goal", "shot"), on("away", "goal")], [away.shots, away.score])
})
