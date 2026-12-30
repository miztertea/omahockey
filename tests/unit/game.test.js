const test = require("node:test"), assert = require("node:assert/strict")
const { load } = require("../load")
const Game = load("data/Game.js"), Events = load("data/Events.js")

const parse = more => Game.parsePlayByPlay(JSON.stringify({
  id: 2026020471, gameState: "LIVE", startTimeUTC: "2026-12-06T00:00:00Z",
  awayTeam: { id: 6, abbrev: "BOS", score: 2, sog: 15 }, homeTeam: { id: 12, abbrev: "CAR", score: 2, sog: 30 },
  periodDescriptor: { number: 2, periodType: "REG", maxRegulationPeriods: 3 },
  clock: { secondsRemaining: 799, running: false, inIntermission: true },
  ...more
}))

test("a reading", () => {
  const game = parse()
  assert.deepEqual([game.id, game.home, game.seconds, game.intermission, game.situation],
    ["2026020471", { abbrev: "CAR", score: 2, shots: 30 }, 799, true, null])
})

test("nonsense makes no reading, or an empty value in it", () => {
  assert.equal(Game.parsePlayByPlay("not json"), null)
  assert.equal(parse({ awayTeam: { abbrev: '<img src="https://example.invalid/t">', score: 1 } }), null)
  assert.equal(parse({ id: "1; rm -rf /" }), null)
  const game = parse({
    awayTeam: { abbrev: "BOS", score: "<b>9</b>", sog: -4 }, situation: { situationCode: "<i>" }, plays: [null, 5, {}]
  })
  assert.deepEqual([game.away.score, game.away.shots, game.situation, game.events], [0, 0, null, []])
})

test("radio only from a proper link", () => {
  const link = "https://example.net/car/20262027/car-radio.m3u8"
  const { radio } = parse({
    awayTeam: { abbrev: "BOS", radioLink: "file:///etc/x.m3u8" }, homeTeam: { abbrev: "CAR", radioLink: link }
  })
  assert.deepEqual(radio, { away: "", home: link })
})

test("a postponed game isn't ahead", () => {
  assert.equal(Game.stateOf({ gameState: "FUT", gameScheduleState: "PPD" }), "PPD")
  assert.equal(Game.stateOf({ gameState: "FUT", gameScheduleState: "OK" }), "FUT")
})

test("the situation on the ice", () => {
  const on = situation => {
    const now = parse({ situation }).situation
    return now && [now.side, now.kind, now.abbrev, now.strength, now.seconds]
  }
  assert.deepEqual(on({ situationCode: "1451", secondsRemaining: 78, homeTeam: { situationDescriptions: ["PP"] } }),
    ["home", "PP", "CAR", "5v4", 78])
  assert.deepEqual(on({ situationCode: "1541" }), ["away", "PP", "BOS", "5v4", -1], "from the code alone")
  assert.deepEqual(on({ situationCode: "0651" }), ["away", "EN", "BOS", "6v5", -1])
  assert.deepEqual(on({ situationCode: "1441" }), ["", "", "", "4v4", -1])
  assert.equal(on({ situationCode: "1551" }), null)
  assert.equal(on({ situationCode: "1331" }), null, "overtime's normal")
  // From an overtime winner: they're leaving the ice.
  const over = ["goal", "period-end"].map((typeDescKey, i) => ({ typeDescKey, situationCode: ["1331", "1340"][i] }))
  assert.equal(parse({ plays: over }).situation, null)
})

// ---- Play by play ----------------------------------------------------------

const AHO = 8478427, SVECHNIKOV = 8480830, MARTINOOK = 8470003, MARCHAND = 8470001, LUCIC = 8470002
const rosterSpots = [[AHO, "Aho"], [SVECHNIKOV, "Svechnikov"], [MARTINOOK, "Martinook"], [MARCHAND, "Marchand"],
  [LUCIC, "Lucic"]].map(([playerId, name]) => ({ playerId, lastName: { default: name } }))
const CAR = 12, BOS = 6

const play = (timeInPeriod, typeDescKey, situationCode, eventOwnerTeamId, details) => ({
  timeInPeriod, typeDescKey, situationCode, periodDescriptor: { number: 1, periodType: "REG" },
  details: { eventOwnerTeamId, ...details }
})
const goal = (time, code, team, scoringPlayerId) => play(time, "goal", code, team, { scoringPlayerId })
const penalty = (time, code, team, committedByPlayerId, typeCode, duration, descKey) =>
  play(time, "penalty", code, team, { committedByPlayerId, typeCode, duration, descKey })

const period = [
  play("01:00", "faceoff", "1551"),
  goal("02:00", "1551", CAR, AHO),
  penalty("03:00", "1551", CAR, SVECHNIKOV, "MIN", 2, "high-sticking"),
  goal("04:00", "1541", CAR, AHO),
  penalty("05:00", "1551", BOS, LUCIC, "MAJ", 5, "fighting"),
  penalty("05:00", "1551", CAR, MARTINOOK, "MAJ", 5, "fighting"),
  penalty("06:00", "1551", BOS, MARCHAND, "MIN", 2, "roughing"),
  penalty("06:00", "1551", CAR, SVECHNIKOV, "MIN", 2, "roughing"),
  penalty("07:00", "1551", CAR, SVECHNIKOV, "MIS", 10, "misconduct"),
  play("08:00", "faceoff", "1551")
]
const after = (...plays) => parse({ rosterSpots, plays: period.concat(plays) })

test("events: fights are listed, offsetting penalties and misconducts aren't", () => {
  assert.deepEqual(after().events.map(e => [e.kind, e.time, e.team, e.who, e.what, e.mins, e.major]), [
    ["goal", "02:00", "CAR", "Aho", "even", 0, false],
    ["penalty", "03:00", "CAR", "Svechnikov", "High-Sticking", 2, false],
    ["goal", "04:00", "CAR", "Aho", "shortHanded", 0, false],
    ["penalty", "05:00", "BOS", "Lucic", "Fighting", 5, true],
    ["penalty", "05:00", "CAR", "Martinook", "Fighting", 5, true]
  ])
})

test("a delayed penalty, from the raised arm to the whistle", () => {
  const arm = play("09:00", "delayed-penalty", "1551", BOS), pulled = play("09:20", "shot-on-goal", "1560", CAR)
  const brief = ({ situation: s }) => s && [s.kind, s.abbrev, s.strength]
  assert.deepEqual(brief(after(arm)), ["DP", "CAR", ""])
  assert.deepEqual(brief(after(arm, pulled)), ["DP", "CAR", "6v5"], "once the goalie is off")
  assert.equal(brief(after(arm, pulled, penalty("09:21", "1560", BOS, MARCHAND, "MIN", 2, "tripping"))), null)
})

test("a pulled goalie shows from the plays, and a goal into the empty net is one", () => {
  const { situation } = after(play("18:30", "shot-on-goal", "0651", BOS))
  assert.deepEqual([situation.kind, situation.abbrev, situation.strength], ["EN", "BOS", "6v5"])
  assert.equal(after(goal("19:00", "0651", CAR, AHO)).events.at(-1).what, "emptyNet")
})

test("infractions go by the rulebook's names", () => {
  const keys = ["interference-goalkeeper", "too-many-men-on-the-ice", "some-new-thing", "high-sticking-double-minor"]
  assert.deepEqual(keys.map(Events.infraction), [
    "Goaltender Interference", "Too Many Men on the Ice", "Some New Thing", "High-Sticking"
  ])
})

test("a shootout: attempts in order, and none of it among the goals", () => {
  const attempt = (typeDescKey, team, code) => ({
    timeInPeriod: "00:00", typeDescKey, situationCode: code, periodDescriptor: { number: 5, periodType: "SO" },
    details: { eventOwnerTeamId: team }
  })
  const game = parse({
    periodDescriptor: { number: 5, periodType: "SO", maxRegulationPeriods: 3 },
    plays: [attempt("period-start", undefined, "1010"), attempt("shot-on-goal", CAR, "1010"),
      attempt("shot-on-goal", BOS, "0101"), attempt("goal", CAR, "1010"), attempt("missed-shot", BOS, "0101")]
  })
  assert.deepEqual(game.shootout, { away: [false, false], home: [false, true] })
  assert.equal(game.situation, null)
  assert.deepEqual(game.events, [])
  assert.equal(parse().shootout, null)
})

// ---- One reading against another -------------------------------------------

const reading = (away, home, more) => Object.assign(parse({
  awayTeam: { abbrev: "CAR", score: away }, homeTeam: { abbrev: "NYR", score: home },
  clock: { secondsRemaining: 600, running: true }, ...more
}), { feed: "game" })

test("goals between two readings", () => {
  const tied = reading(1, 1), ahead = reading(2, 1)
  assert.deepEqual(Game.goalsBetween(tied, ahead), ["away"])
  assert.deepEqual(Game.goalsBetween(tied, reading(2, 2)), ["away", "home"])
  assert.deepEqual(Game.goalsBetween(ahead, tied), [], "one taken back")
  assert.deepEqual(Game.goalsBetween(undefined, ahead), [])
  const shootout = { periodDescriptor: { number: 5, periodType: "SO" } }
  assert.deepEqual(Game.goalsBetween(tied, reading(2, 1, shootout)), [], "a shootout's winner isn't a goal")
})

test("a new period, once", () => {
  const at = (number, inIntermission = false, periodType = "REG", gameState = "LIVE") =>
    reading(1, 1, { gameState, clock: { inIntermission }, periodDescriptor: { number, periodType } })
  const { startedPeriod } = Game
  assert.ok(startedPeriod(at(1, true), at(2)))
  assert.ok(startedPeriod(at(1, true), at(1, false)) === false, "back in the first")
  assert.ok(startedPeriod(at(2, true), at(2)), "the league can be ahead of itself")
  assert.ok(!startedPeriod(at(1), at(2, true)) && !startedPeriod(at(2), at(2)))
  assert.ok(!startedPeriod(at(0, false, "REG", "PRE"), at(1)), "that's the puck drop")
  assert.ok(!startedPeriod(at(3, true), at(4, false, "OT")), "that's overtime")
})

test("on a power play, once", () => {
  const on = (kind, side) => ({ situation: kind && { kind, side }, powerPlay: null }), { wentOnPowerPlay } = Game
  assert.equal(wentOnPowerPlay(on(null), on("PP", "home")), "home")
  assert.equal(wentOnPowerPlay(on("DP", "home"), on("PP", "home")), "home")
  assert.equal(wentOnPowerPlay(on("PP", "home"), on("PP", "away")), "away")
  assert.equal(wentOnPowerPlay(on("PP", "home"), on("PP", "home")), "", "a second one")
  assert.equal(wentOnPowerPlay(on("PP", "home"), on(null)), "")
})

test("the rest of what happens in between", () => {
  const goal = (who, team = "CAR") => ({ kind: "goal", player: who, who, team })
  const fight = (who, team, period = 1, time = "05:00") =>
    ({ kind: "penalty", what: "Fighting", who, team, period, time })
  const at = more => ({ ...reading(1, 1), ...more })
  const between = (before, after) => Game.moments(at(before), at(after)).map(({ kind, side, about }) =>
    [kind, side, about.period ?? about])
  const two = [goal("Aho"), goal("Aho"), goal("Fox", "NYR")], en = { situation: { kind: "EN", side: "home" } }

  assert.deepEqual(between({}, {}), [])
  assert.deepEqual(between({ period: 1 }, { period: 2, intermission: true }), [["break", "", 1]],
    "the league can be ahead of itself")
  assert.deepEqual(between({ intermission: true }, { intermission: true }), [])
  assert.deepEqual(between({ periodType: "OT" }, { periodType: "SO" }), [["shootout", "", ""]])
  assert.deepEqual([between({}, en), between(en, en)], [[["pulled", "home", ""]], []])
  assert.deepEqual(between({ events: two }, { events: two.concat(goal("Aho")) }), [["hatTrick", "away", "Aho"]])
  assert.deepEqual(between({ events: two.concat(goal("Aho")) }, { events: two.concat(goal("Aho"), goal("Aho")) }), [])
  const [one, both] = [[fight("Reaves", "CAR")], [fight("Reaves", "CAR"), fight("Carrier", "NYR")]]
  assert.deepEqual([between({}, { events: one }), between({ events: one }, { events: both })],
    [[], [["fight", "", "Reaves – Carrier"]]])
  const alone = [fight("X", "CAR")], [a, b] = [fight("A", "CAR", 2), fight("B", "NYR", 2)]
  assert.deepEqual(between({ events: alone }, { events: alone.concat(a, b) }), [["fight", "", "A – B"]],
    "one with nobody to fight stays out of the next")
  assert.deepEqual(between({ events: alone.concat(b) }, { events: alone.concat(b, a) }), [["fight", "", "A – B"]],
    "in the same order whoever's penalty came first")
  assert.deepEqual(between({ feed: "scores" }, { ...en, events: both }), [], "the scores didn't say")
  assert.deepEqual(between({}, { ...en, state: "FINAL" }), [])
})

test("into overtime, once", () => {
  const at = (number, periodType, gameState = "LIVE") =>
    reading(1, 1, { gameState, periodDescriptor: { number, periodType } })
  assert.ok(Game.wentToOvertime(at(3, "REG"), at(4, "OT")))
  assert.ok(!Game.wentToOvertime(at(4, "OT"), at(5, "OT")))
  assert.ok(!Game.wentToOvertime(at(4, "OT"), at(5, "SO")))
  assert.ok(!Game.wentToOvertime(at(3, "REG"), at(4, "OT", "FINAL")), "over already")
})

// A game's readings as [published, left, more], in seconds, each in half a second later and on the
// screen after the delay, as the Feed has it: what the clock says every second, or what read makes of it.
function watch(readings, delay = 25, read = Game.secondsLeft) {
  const copies = readings.map(([at, seconds, more]) => ({ id: "2026020001", state: "LIVE", period: 1,
    periodType: "REG", running: true, intermission: false, seconds, whistles: [], at: at * 1000,
    taken: (at + delay) * 1000, came: at + 1, ...more }))
  let shown = null, waiting = [], tape = []
  const put = (game, now) => {
    const next = { ...game, clock: Game.plan(tape, shown, game, delay * 1000, now) }
    Game.fitSituation(shown, next, now)
    shown = next
  }
  return Array.from({ length: readings[readings.length - 1][0] + delay + 1 }, (_, second) => {
    const now = second * 1000, came = copies.filter(copy => copy.came === second)
    for (const game of came) {
      tape = Game.addReading(tape, game, game.at)
      if (shown) waiting.push(game)
      else put(game, now)
    }
    if (came.length && waiting.length) shown = { ...shown, clock: Game.plan(tape, shown, shown, delay * 1000, now) }
    const due = waiting.filter(game => game.taken <= now)
    waiting = waiting.filter(game => game.taken > now)
    for (const game of due) put(game, now)
    return shown && read(shown, now)
  }).filter(left => left !== null)
}
const steps = shown => shown.slice(1).map((left, i) => shown[i] - left)

test("a clock only counts, and is put right where it stands", () => {
  // From Pittsburgh at Carolina. The league's own goes 30, 16, 15, 24 and 21 in 20 seconds.
  const faceoff = { whistles: [1021] }
  const shown = watch([[0, 1025, { running: false }], [20, 1021, { running: false, ...faceoff }], [60, 1013, faceoff],
    [80, 983, faceoff], [100, 967, faceoff], [120, 952, faceoff], [140, 928, faceoff], [160, 907, faceoff]])
  assert.deepEqual([...new Set(steps(shown))].sort(), [0, 1])
  const stood = shown.filter((left, i) => left === shown[i - 1])
  assert.deepEqual([...new Set(stood)], [1025, 1021], "only at the whistles")
})

const copy = (at, seconds, more) =>
  ({ at: at * 1000, period: 1, seconds, running: true, whistles: [], ...more })
const tapeOf = readings => readings.reduce((tape, r) => Game.addReading(tape, r, r.at), [])
const live = (seconds, more) => ({ id: "2026020001", state: "LIVE", period: 1, periodType: "REG", running: true,
  intermission: false, seconds, taken: 0, whistles: [], ...more })
const at = (clock, ...seconds) => seconds.map(later => Game.secondsLeft({ clock }, later * 1000))

test("the stops of a period: the whistles and where the clock stood, the newest first", () => {
  const stops = (...readings) => Game.stopsOf(tapeOf(readings), live(0))
  assert.deepEqual(stops(copy(0, 900)), [1200])
  assert.deepEqual(stops(copy(0, 900, { whistles: [901] }), copy(20, 899, { running: false })), [1200, 901],
    "within 2 seconds of each other is one")
  assert.deepEqual(stops(copy(0, 900, { whistles: [950] }), copy(20, 880, { whistles: [950, 890] })),
    [1200, 950, 890])
  assert.deepEqual(stops(copy(0, 900, { period: 2, running: false })), [1200], "another period's")
  const overtime = { periodType: "OT", period: 4 }
  assert.deepEqual(Game.stopsOf([], live(0, overtime)), [300])
  assert.deepEqual(Game.stopsOf([], live(0, { ...overtime, id: "2026030001" })), [1200], "in the playoffs")
})

test("time put back on the clock counts for what was heard before too", () => {
  const tape = tapeOf([copy(0, 620), copy(20, 600, { running: false }),
    copy(40, 604, { running: false })])
  assert.deepEqual(tape.map(r => r.seconds), [620, 604, 604])
  assert.deepEqual(tapeOf([copy(0, 9, { period: 1 }), copy(1, 9, { period: 2 }),
    copy(2, 9, { period: 3 })]).map(r => r.period), [2, 3], "two periods are kept")
})

test("a plan stands at a stop, and counts to the next from when play went on", () => {
  // Play went on from the whistle at 10:00 at second 100, so from 125 on our clock.
  const tape = tapeOf([copy(90, 600, { running: false }), copy(110, 590, { whistles: [600] })])
  const clock = Game.plan(tape, null, live(600, { running: false }), 25000, 115000)
  assert.deepEqual(at(clock, 115, 124, 125, 135, 1000), [600, 600, 600, 590, 530])
  assert.equal(Game.standsAt({ clock }, 130000), 195000, "a minute past the last news")
})

test("a running game with nothing on the tape stands where its copy does", () => {
  assert.deepEqual(at(Game.plan([], null, live(492), 25000, 100000), 100, 160), [492, 492])
  const overtime = live(132, { periodType: "OT", period: 4 })
  assert.deepEqual(at(Game.plan([], null, overtime, 25000, 100000), 100), [132])
})

test("a plan leaves a counting clock alone, and goes back to a whistle it ran past", () => {
  const tape = tapeOf([copy(90, 600, { running: false }), copy(110, 590, { whistles: [600] })])
  const shown = { ...live(590), clock: [{ seconds: 600, since: 125000, until: 530 }] }
  const later = (readings, now) => Game.plan(readings.reduce((all, r) => Game.addReading(all, r, r.at), tape), shown,
    live(590, { taken: now - 1000 }), 25000, now)
  const same = later([copy(130, 570)], 140000)
  assert.deepEqual(at(same, 140, 145), [585, 580], "news of a stretch that's on changes nothing")
  const whistle = later([copy(130, 588, { running: false, whistles: [600, 588] })], 145000)
  assert.deepEqual(at(whistle, 145, 150), [588, 588], "back up, to stand")
})

test("a clock that stood too low goes back up and counts, without waiting to be caught up with", () => {
  // It waited a minute past the last news, at 8:50, and then hears of the whistle it was at.
  const tape = tapeOf([copy(0, 600, { running: false }), copy(20, 590, { whistles: [600] }),
    copy(90, 570, { running: false }), copy(110, 560, { whistles: [600, 570] })])
  const shown = { ...live(590, { taken: 100000 }), clock: [{ seconds: 600, since: 10000, until: 530 }] }
  const clock = Game.plan(tape, shown, live(560, { taken: 110000 }), 0, 112000)
  assert.deepEqual(at(clock, 112, 122), [558, 548])
})

test("a clock that's stopped when first seen stands, and doesn't go up for where it's been", () => {
  const tape = tapeOf([copy(0, 600, { running: false })])
  const clock = Game.plan(tape, null, live(600, { running: false, taken: 25000 }), 25000, 0)
  assert.deepEqual(at(clock, 0, 20, 100), [600, 600, 600])
  const shown = { ...live(600, { running: false }), clock }
  assert.deepEqual(at(Game.plan(tape, shown, shown, 25000, 5000), 7, 100), [600, 600])
})

test("a game first seen in mid-play starts from the last whistle, not from one before it", () => {
  // Play went on from 0:45 at second 0 at the latest, so from 25 on our clock.
  const tape = tapeOf([copy(21, 24, { whistles: [88, 53, 45] })])
  const clock = Game.plan(tape, null, live(24, { whistles: [88, 53, 45] }), 25000, 21000)
  assert.deepEqual(at(clock, 21, 25, 26, 46), [45, 45, 44, 24])
})

test("a clock that ran 2 seconds or less past a whistle stays where it is", () => {
  const tape = tapeOf([copy(90, 600, { running: false }), copy(110, 590, { whistles: [600] }),
    copy(130, 581, { running: false, whistles: [600, 581] })])
  const shown = { ...live(590), clock: [{ seconds: 600, since: 125000, until: 530 }] }
  assert.deepEqual(at(Game.plan(tape, shown, live(581, { running: false }), 25000, 145000), 145), [580])
})

test("a restart heard of 2 seconds late, from a second or two off its stop, skips nothing", () => {
  // Play went on at second 35 on our clock, which stands 2 seconds over the whistle.
  const tape = tapeOf([copy(0, 600, { running: false }), copy(20, 590, { whistles: [600] })])
  const shown = { ...live(590), clock: [{ seconds: 602, since: 0, until: 602 }] }
  assert.deepEqual(at(Game.plan(tape, shown, live(590), 25000, 37000), 37, 38), [602, 601])
})

test("a delay changed while the clock counts, with a stopped copy up, goes on counting", () => {
  const tape = tapeOf([copy(0, 600, { running: false }), copy(20, 585, { whistles: [600] }),
    copy(40, 565, { whistles: [600] })])
  const shown = { ...live(600, { running: false }), clock: [{ seconds: 560, since: 90000, until: 505 }] }
  const clock = Game.plan(tape, null, shown, 30000, 90000)
  assert.deepEqual(at(clock, 90, 93), [545, 542])
})

test("a lagging copy from the scores doesn't put the game's clock back up", () => {
  const own = { feed: "game" }, tape = tapeOf([copy(0, 600, { running: false, ...own }), copy(40, 585, own),
    copy(60, 565, own), copy(65, 600, { running: false, feed: "scores" })])
  assert.deepEqual(tape.map(r => r.seconds), [600, 585, 565, 600])
  const alone = tapeOf([copy(0, 585, { feed: "scores" }), copy(20, 600, { running: false, feed: "scores" })])
  assert.deepEqual(alone.map(r => r.seconds), [600, 600], "the scores still put their own right")
})

test("2 seconds or less off where it stands is left alone", () => {
  const stood = left => Game.plan(tapeOf([copy(0, 600, { running: false })]),
    { ...live(600, { running: false }), clock: [{ seconds: left, since: 0, until: left }] }, live(600), 25000, 30000)
  assert.deepEqual([598, 601, 605].map(left => at(stood(left), 40)[0]), [598, 601, 600])
})

test("a goal or penalty goes up once our clock stands where it was, and nothing from later", () => {
  const side = score => ({ score }), goal = (time, period = 1) => ({ time, period })
  const game = (seconds, score, events, more) => ({ ...live(seconds), feed: "game", taken: 99000, away: side(0),
    home: side(score), events, ...more })
  const shown = game(600, 0, [], { clock: [{ seconds: 600, since: 0, until: 590 }] })
  const due = (next, more, now = 20000) => Game.isDue(next, { ...shown, ...more }, now)
  const scored = game(590, 1, [goal("10:10")])
  assert.ok(due(scored))
  assert.ok(!due(scored, {}, 5000), "our clock is still counting")
  assert.ok(!due(game(595, 1, [goal("10:05")]), {}, 5000), "even for a goal from before it")
  assert.ok(due(scored, { clock: [{ seconds: 590, since: 0, until: 590 }, { seconds: 590, since: 21000, until: 0 }] },
    20100), "a timer is a little late, with the count a moment off")
  assert.ok(due(game(500, 1, [goal("10:10")])), "from a copy that shows play going on")
  assert.ok(due(game(590, 0, [goal("10:10")])), "a penalty")
  assert.ok(!due(game(590, 0, [])), "nothing new")
  assert.ok(!due(game(500, 2, [goal("10:10"), goal("11:40")])), "a later goal in it")
  assert.ok(!due(game(590, 1, [goal("0:20", 2)], { period: 2 })), "the next period")
  assert.ok(!due(game(590, 1, [goal("10:10")], { periodType: "SO" })), "a shootout")
  assert.ok(!due(game(590, 1, [goal("10:10")], { intermission: true })), "an intermission")
  assert.ok(!due(game(0, 1, [goal("10:10")], { state: "FINAL" })), "over, and not by a winner in overtime")
  assert.ok(!due(game(0, 1, [goal("3:30")], { state: "FINAL", periodType: "OT" }), { periodType: "OT",
    clock: [{ seconds: 150, since: 0, until: 150 }] }), "a winner that's later than our clock")
  assert.ok(due(game(90, 1, [goal("3:30")], { state: "FINAL", periodType: "OT" }), { periodType: "OT",
    clock: [{ seconds: 90, since: 0, until: 90 }] }), "an overtime winner")
  assert.ok(due(game(590, 1, [], { feed: "scores" }), { feed: "scores" }))
  assert.ok(!due(game(500, 1, [], { feed: "scores" }), { feed: "scores" }), "the scores go by their clock")
  assert.ok(!due(game(590, 1, [], { feed: "scores" })), "not over the game's own feed")
  assert.ok(due({ ...scored, taken: 20000 }, {}, 20000), "as old as the delay")
  assert.ok(!Game.isDue(scored, undefined, 20000))
})

test("a break counts down, and is put right when it's really somewhere else", () => {
  const rest = { running: false, intermission: true }
  const shows = (previous, seconds, taken) => {
    const clock = previous && [{ seconds: previous, since: 0, until: 0 }]
    return at(Game.plan([], clock && { ...live(previous, rest), clock }, live(seconds, { ...rest, taken }), 25000,
      13000), 13)[0]
  }
  assert.deepEqual([shows(600, 605, 10000), shows(600, 588, 10000), shows(600, 580, 10000), shows(600, 900, 10000)],
    [587, 587, 577, 897])
  assert.equal(shows(null, 605, 10000), 602, "a new one is taken as it is")
  assert.equal(Game.plan([], null, live(0, { state: "FINAL" }), 25000, 0), null)
})

test("a power play goes by the clock", () => {
  const at = (seconds, left, more) =>
    ({ state: "LIVE", running: true, seconds, taken: 0, situation: { seconds: left }, ...more })
  assert.equal(Game.penaltyLeft(at(600, 60), 15000), 45)
  assert.equal(Game.penaltyLeft(at(600, -1), 0), -1)
  assert.equal(Game.penaltyLeft(at(600, 120, { clock: [{ seconds: 605, since: 0, until: 590 }] }), 0), 120, "not yet")
  const smoothed = (left, side) => {
    const next = at(590, left, { situation: { seconds: left, side } })
    Game.fitSituation(at(600, 60, { situation: { seconds: 60, side: "home" } }), next, 0)
    return next.situation.seconds
  }
  assert.deepEqual([48, 51, 52, 53, 120].map(left => smoothed(left, "home")), [50, 50, 50, 53, 120])
  assert.equal(smoothed(51, "away"), 51, "the other side's")
  const last = at(877, 1, { situation: { seconds: 1, side: "home" } })
  Game.fitSituation(at(900, 22, { situation: { seconds: 22, side: "home" } }), last, 0)
  assert.equal(last.situation.seconds, 0, "up, not unknown")

  // Called at 990 after a faceoff's wait, so the clock on the screen is behind every copy.
  const on = seconds => ({ situation: { side: "home", seconds }, whistles: [1000] })
  const shown = watch([[0, 1020, { running: false }], [20, 1000, { running: false, whistles: [1000] }],
    [40, 990, on(120)], [60, 972, on(101)], [80, 952, on(80)], [100, 932, on(62)], [120, 912, on(42)]], 25,
    (game, now) => [Game.secondsLeft(game, now), Game.penaltyLeft(game, now)]).filter(([, left]) => left >= 0)
  const game = steps(shown.map(([clock]) => clock)), power = steps(shown.map(([, left]) => left))
  power.forEach((step, i) => assert.equal(step, shown[i + 1][1] === 120 ? 0 : game[i], `at ${shown[i][0]}`))
  assert.ok(shown.every(([clock, left]) => clock < 990 || left === 120), "not before the clock gets there")
  assert.ok(shown[shown.length - 1][1] < 60, "and it does count")
})

test("a power play first seen behind its copy counts from the call, with our clock", () => {
  // Called at 19:37 (1177 left), in a copy taken 10 seconds later, with our clock still at the call.
  const call = { kind: "penalty", period: 1, team: "BOS", time: "0:23" }
  const fit = (left, more) => {
    const next = { ...live(1167), away: { abbrev: "BOS" }, home: { abbrev: "NYI" }, events: [call],
      situation: { kind: "PP", side: "home", seconds: 110 },
      clock: [{ seconds: left, since: 0, until: left }], ...more }
    Game.fitSituation(null, next, 0)
    return Game.penaltyLeft(next, 0)
  }
  assert.deepEqual([1177, 1172, 1167].map(left => fit(left)), [120, 115, 110])
  assert.equal(fit(1190), 120, "not more than it had at the call")
  assert.equal(fit(1177, { events: [], feed: "scores" }), 110, "the scores don't say when")
})

test("a copy that's up early leaves its raised arm and pulled goalie for our clock to get to", () => {
  const shows = (kind, seconds, taken, before = null) => {
    const next = { ...live(seconds, { taken }), situation: { kind, side: "home", seconds: -1 },
      clock: [{ seconds: 600, since: 0, until: 600 }] }
    Game.fitSituation({ ...live(600), situation: before && { kind: before, side: "home" } }, next, 0)
    return next.situation?.kind ?? ""
  }
  assert.deepEqual(["DP", "EN", "PP"].map(kind => shows(kind, 560, 9000)), ["", "", "PP"])
  assert.equal(shows("EN", 560, 9000, "EN"), "EN", "already pulled")
  assert.equal(shows("DP", 600, 9000), "DP", "from no later than our clock")
  assert.equal(shows("DP", 560, 0), "DP", "as old as the delay")
})

test("with nothing new for a minute, the clock waits", () => {
  const live = { state: "LIVE", running: true, seconds: 600, taken: 0, situation: { seconds: 100 } }
  assert.deepEqual([50, 60, 600].map(later => Game.secondsLeft(live, later * 1000)), [550, 540, 540])
  assert.equal(Game.penaltyLeft(live, 600000), 40)
  assert.equal(Game.secondsLeft({ ...live, running: false, intermission: true }, 300000), 300, "but a break goes on")

  const old = (game, later) => Game.isOld({ ...live, taken: 1000, ...game }, 1000 + later * 1000)
  assert.deepEqual([old({}, 60), old({}, 61), old({ running: false }, 61)], [false, true, true])
  assert.ok(!old({ state: "FINAL" }, 9000) && !old({ taken: 0 }, 9000), "over, or not read yet")
})

test("an overtime doesn't run out faster than time does", () => {
  const at = (seconds, taken, more) => ({ periodType: "OT", running: true, seconds, taken: taken * 1000, ...more })
  const after = (previous, next) => { Game.holdOvertime(previous, next); return [next.seconds, next.running] }
  // From Vegas at Minnesota, before the winner was in.
  assert.deepEqual(after(at(275, 0), at(0, 20, { running: false })), [275, false])
  assert.deepEqual(after(at(275, 20, { running: false }), at(0, 40, { running: false })), [275, false], "and again")
  assert.deepEqual(after(at(275, 40, { running: false }), at(269, 60)), [269, true])
  assert.deepEqual(after(at(30, 0), at(0, 20, { running: false })), [0, false], "that's the end of it")
  assert.deepEqual(after(at(275, 0), at(0, 300, { running: false })), [0, false], "after a while without news")
  assert.deepEqual(after(at(275, 0, { periodType: "REG" }), at(0, 20)), [0, true])
  assert.deepEqual(after(undefined, at(0, 20)), [0, true])
})

test("the other feed can be behind; the same one only steps back for a reason", () => {
  const early = reading(1, 1), late = reading(2, 1, { clock: { secondsRemaining: 500 } })
  const other = game => ({ ...game, feed: "scores" })
  assert.ok(Game.isStale(late, other(early)))
  assert.ok(!Game.isStale(late, early))
  assert.ok(!Game.isStale(early, other(late)))
  assert.ok(Game.isStale(reading(2, 1, { gameState: "OFF" }), other(late)))
  assert.ok(!Game.isStale(undefined, early))
  const third = reading(3, 1, { clock: { secondsRemaining: 5 } })
  const overtime = seconds => reading(4, 1, {
    periodDescriptor: { number: 4, periodType: "OT" }, clock: { secondsRemaining: seconds }
  })
  assert.ok(Game.isStale(overtime(290), other(third)) && !Game.isStale(third, other(overtime(290))))
  assert.ok(Game.isStale(overtime(100), other(overtime(200))))
})

test("the last scorer, once the goal is listed", () => {
  const game = {
    away: { abbrev: "PIT", score: 0 }, home: { abbrev: "CAR", score: 2 },
    events: [{ kind: "goal", team: "CAR", who: "Aho" }, { kind: "penalty", team: "CAR", who: "Slavin" }]
  }
  assert.equal(Game.lastScorer(game, "home"), "")
  game.events.push({ kind: "goal", team: "CAR", who: "Jarvis" })
  assert.equal(Game.lastScorer(game, "home"), "Jarvis")
})

test("a power play ends when it's up, whatever the latest play says", () => {
  const at = (secondsRemaining, situation, plays, score = 2) => parse({
    periodDescriptor: { number: 1, periodType: "REG" }, clock: { secondsRemaining, running: true }, situation, plays,
    homeTeam: { id: 12, abbrev: "CAR", score }
  })
  const play = (timeRemaining, situationCode, typeDescKey = "hit") =>
    ({ timeRemaining, situationCode, typeDescKey, periodDescriptor: { number: 1, periodType: "REG" } })
  const shown = readings => {
    let previous = null
    return readings.map(game => {
      game.powerPlay = Game.powerPlay(previous, game)
      if (Game.isPowerPlayOver(game)) game.situation = null
      previous = game
      return game.situation?.kind ?? ""
    })
  }
  const own = seconds => ({ situationCode: "1451", secondsRemaining: seconds })
  const during = play("14:40", "1451"), after = play("13:30", "1451")
  // From Vegas at Minnesota: called at 16:07, up at 14:07, and no play until 13:00.
  assert.deepEqual(shown([at(967, own(120), []), at(850, null, [during]), at(833, null, [during]),
    at(803, null, [during]), at(772, null, [play("13:00", "1551")])]), ["PP", "PP", "", "", ""])
  assert.deepEqual(shown([at(967, own(120), []), at(800, null, [during, after])]), ["PP", "PP"], "another one")
  assert.deepEqual(shown([at(870, null, [during]), at(800, null, [during])]), ["PP", "PP"], "nobody said how long")
  // The same game: a goal ends it, and the score is there before the goal's play.
  const goal = play("14:20", "1451", "goal")
  assert.deepEqual(shown([at(967, own(120), []), at(860, null, [during], 3), at(860, null, [goal], 3)]), ["PP", "", ""])
  assert.deepEqual(shown([at(967, own(120), []), at(860, own(13), [goal], 3)]), ["PP", "PP"], "a major")

  const inOvertime = game => ({ periodDescriptor: { number: 4, periodType: "OT" }, ...game })
  const overtime = (secondsRemaining, situation, plays) => parse(inOvertime({
    clock: { secondsRemaining, running: true }, situation, plays: plays.map(inOvertime)
  }))
  const faceoff = { timeRemaining: "04:50", situationCode: "1341", typeDescKey: "faceoff" }
  assert.deepEqual(shown([overtime(290, { situationCode: "1341", secondsRemaining: 60 }, []),
    overtime(250, null, [faceoff]), overtime(225, null, [faceoff])]), ["PP", "PP", ""], "in overtime")
})

test("a power play is one, whatever a copy leaves out", () => {
  const at = (seconds, kind, left, side = "home") => ({
    state: "LIVE", period: 1, seconds, away: { score: 0 }, home: { score: 0 },
    situation: kind ? { kind, side, seconds: left } : null
  })
  const told = readings => {
    const found = []
    readings.reduce((previous, next) => {
      next.powerPlay = Game.powerPlay(previous, next)
      if (previous && Game.wentOnPowerPlay(previous, next)) found.push(next.seconds)
      return next
    }, null)
    return found
  }
  assert.deepEqual(told([at(1090), at(1075, "PP", 120), at(1060), at(1050, "PP", 95)]), [1075], "from a recording")
  assert.deepEqual(told([at(200), at(190, "PP", 120), at(180, "EN", -1), at(170, "PP", 100)]), [190], "a goalie pulled")
  assert.deepEqual(told([at(1035, "PP", 75), at(928), at(952, "PP", 7)]), [], "an older copy, from a recording")
  assert.deepEqual(told([at(900), at(890, "PP", 120), at(800), at(700, "PP", 120)]), [890, 700], "another one")
  assert.deepEqual(told([at(900), at(890, "PP", 120), at(880, "PP", 110, "away")]), [890, 880], "the other side's")

  const scored = game => ({ ...game, home: { score: 1 } })
  assert.deepEqual(told([at(900), at(890, "PP", 120), scored(at(880)), scored(at(865, "PP", 120))]), [890, 865],
    "another one soon after a goal")
  assert.deepEqual(told([at(900), at(890, "PP", 300), scored(at(880, "PP", 290)), scored(at(870)),
    scored(at(860, "PP", 270))]), [890], "a major goes on after a goal")
  assert.deepEqual(told([at(900), at(890, "PP", 300), scored(at(880)), scored(at(860, "PP", 270))]), [890],
    "also when the goal's copy leaves it out")
  assert.deepEqual(told([at(900), at(890, "PP", 40), scored(at(880, "PP", 100)), scored(at(870)),
    scored(at(860, "PP", 80))]), [890], "and so does five on three, as five on four")

  const late = (id, period, game) => ({ ...game, id, period, periodType: period > 3 ? "OT" : "REG" })
  const intoOvertime = (id, length) => told([late(id, 3, at(40)), late(id, 3, at(30, "PP", 90)),
    { ...late(id, 3, at(900)), intermission: true }, late(id, 4, at(length, "PP", 60))])
  assert.deepEqual(intoOvertime("2026020471", 300), [30], "from the 3rd into overtime")
  assert.deepEqual(intoOvertime("2026030111", 1200), [30], "and in the playoffs")
})
