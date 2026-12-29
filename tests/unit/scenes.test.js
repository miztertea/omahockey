// Short pieces of real games, under made-up names, played in pretend time: see CONTRIBUTING.md.
const test = require("node:test"), assert = require("node:assert/strict")
const fs = require("node:fs"), path = require("node:path"), zlib = require("node:zlib")
const { load, root } = require("../load")
const recording = require("../recording")
const { play, measure, announced } = require("../scenes")

const Game = load("data/Game.js"), Teams = load("data/Teams.js")
const file = path.join(root, "tests/scenes/scenes.jsonl.gz")
const list = JSON.parse(fs.readFileSync(path.join(root, "tests/scenes/scenes.json"), "utf8"))
const source = recording.load(file)

const all = (copies, test) => copies.every(test)
// Whether the copies go through these, in this order.
const inOrder = (copies, ...tests) => copies.reduce((n, copy, i) => tests[n]?.(copy, copies[i - 1]) ? n + 1 : n, 0)
  === tests.length
const running = g => g.running, stopped = g => !g.running
const goals = g => g.events.filter(e => e.kind === "goal")
const newGoal = (g, before) => !!before && goals(g).length > goals(before).length
const scoreOf = g => g.away.score + g.home.score
const kind = which => g => g.situation?.kind === which
const leftOf = ({ time }, length = 1200) => length - time.split(":").reduce((m, s) => m * 60 + Number(s), 0)

// That each scene holds what it's named after, by what's in its copies.
const HOLDS = {
  "normal-play": c => all(c, running),
  "stop-restart": c => inOrder(c, running, stopped, running),
  "same-copy": c => c.length > 2 && all(c, g => g.state === "PRE" && g.seconds === 1200),
  "intermission": c => c.length > 2 && all(c, g => g.intermission),
  "late-whistle": c => inOrder(c, running, stopped, running),
  "late-whistle-2": c => inOrder(c, running, stopped, running, stopped),
  "before-or-after": c => inOrder(c, running, (g, b) => stopped(g) && newGoal(g, b) && g.seconds === b.seconds,
    running),
  "goal-off-by-2": c => inOrder(c, (g, b) => newGoal(g, b) && leftOf(goals(g).at(-1)) - g.seconds === 2),
  "goal-entered-late": c => inOrder(c, (g, b) => newGoal(g, b) && leftOf(goals(g).at(-1)) - g.seconds > 15),
  "penalty-at-stop": c => inOrder(c, running, (g, b) => stopped(g) && g.events.length > b.events.length),
  "power-play-runs-out": c => inOrder(c, kind("PP"), g => !g.situation || g.powerPlayOver)
    && scoreOf(c[0]) === scoreOf(c.at(-1)),
  "power-play-goal": c => inOrder(c, kind("PP"), newGoal),
  "delayed-penalty": c => inOrder(c, kind("DP"), kind("PP")),
  "two-stops": c => inOrder(c, (g, b) => !!b
    && g.whistles.filter(at => !b.whistles.some(was => Math.abs(was - at) <= 2)).some((at, i, fresh) =>
      Math.abs(at - fresh[0]) > 2)),
  "puck-drop": c => inOrder(c, g => stopped(g) && g.seconds === 1200, running),
  "period-end": c => inOrder(c, running, g => g.seconds === 0 && !g.intermission, g => g.intermission),
  "period-start": c => inOrder(c, g => g.intermission, g => g.period === 2 && g.seconds === 1200, running),
  "final": c => inOrder(c, running, g => g.state === "FINAL"),
  "fights": c => c.at(-1).events.filter(e => e.what === "Fighting").length >= 2,
  "clock-put-back": c => inOrder(c, stopped, (g, b) => stopped(g) && g.seconds === b.seconds + 5),
  "goal-taken-back": c => inOrder(c, newGoal, (g, b) => scoreOf(g) < scoreOf(b)),
  "network-loss": (c, copies) => copies.some((copy, i) => i && copy.at - copies[i - 1].at > 60000),
  "five-on-three": c => inOrder(c, g => kind("PP")(g) && /5v3|3v5/.test(g.situation.strength)),
  "double-minor": c => inOrder(c, g => g.events.some(e => e.mins === 4) && g.situation?.seconds > 120),
  "empty-net": c => inOrder(c, kind("EN")),
  "overtime-winner": c => inOrder(c, g => g.periodType === "OT" && g.state !== "FINAL",
    (g, b) => g.state === "FINAL" && newGoal(g, b)),
  "no-delay": c => inOrder(c, running, stopped, running),
  "short-delay": c => inOrder(c, running, stopped, running),
  "scores-only": c => c[0].events.length === 0 && inOrder(c, running, (g, b) => scoreOf(g) > scoreOf(b))
}

const clock = left => `${Math.floor(left / 60)}:${String(left % 60).padStart(2, "0")}`
const scenes = list.map((scene, i) => ({ ...scene, id: source.games[i].id, teams: source.games[i] }))

test("the scenes that are listed are the ones in the file", () => {
  assert.deepEqual(source.games.map(game => game.scene), list.map(scene => scene.name))
  assert.deepEqual(Object.keys(HOLDS).sort(), list.map(scene => scene.name).sort())
})

test("no real team or player is in the file", () => {
  // "MIN" is also what the league calls a minor penalty.
  const text = zlib.gunzipSync(fs.readFileSync(file)).toString().replaceAll('typeCode\\":\\"MIN', "")
  const real = Teams.TEAMS.flatMap(({ abbrev, name }) => [`\\b${abbrev}\\b`, name, Teams.nickname(abbrev)])
  assert.deepEqual(real.filter(word => new RegExp(word).test(text)), [])
  const names = [...text.matchAll(/lastName\\":\{\\"default\\":\\"(.*?)\\"/g)].map(match => match[1])
  assert.ok(names.length && all(names, name => /^Skater\d+$/.test(name)))
})

for (const scene of scenes) {
  test(`${scene.name}: holds what it says`, () => {
    const { copies } = play(source, scene.id, scene)
    assert.ok(HOLDS[scene.name](copies.map(copy => copy.game), copies))
  })

  // corrections: from what to what, stands: what the clock stood at, pauses: where it waited in mid-play.
  test(`${scene.name}: the clock`, () => {
    const seen = measure(play(source, scene.id, scene), scene.delay), expected = scene.expect
    assert.deepEqual(seen.changes, [], "changed while counting")
    assert.deepEqual(seen.pauses.map(pause => pause.left), expected.pauses ?? [], "stopped in mid-play")
    assert.deepEqual(seen.corrections.map(({ from, to }) => [from, to]), expected.corrections ?? [])
    assert.deepEqual(seen.stands, expected.stands ?? [])
  })

  test(`${scene.name}: the news`, () => {
    const { seconds } = play(source, scene.id, scene), expected = scene.expect
    const { events } = measure({ seconds, copies: [] }, scene.delay)
    assert.deepEqual(events.map(e => `${e.kind} ${e.period} ${clock(e.left)} ${e.when}`), expected.events ?? [],
      "each goal and penalty once, and against its stop")
    // Only where it's the early release that's being tried: seconds from our clock getting there.
    if (expected.waits) assert.deepEqual(events.map(e => e.wait), expected.waits, "up as soon as it can be")
    const power = seconds.find(s => s.game.situation?.kind === "PP")
    if (expected.pp) assert.equal(Math.ceil(Game.penaltyLeft(power.game, power.now)), expected.pp, "power play")
    assert.deepEqual(announced(seconds), { goals: expected.goals ?? [], finals: expected.finals ?? 0,
      powerPlays: expected.powerPlays ?? [], situations: expected.situations ?? [], moments: expected.moments ?? [] })
  })
}
