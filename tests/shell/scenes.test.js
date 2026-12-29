// The scenes through the real Feed, all at once, each in a Feed of its own. tests/unit/scenes.test.js
// plays them in pretend time and says what the clock does in each; this one is at the speed it was, and
// checks that the plugin does the same: see CONTRIBUTING.md.
const test = require("node:test"), assert = require("node:assert/strict")
const fs = require("node:fs"), path = require("node:path")
const { run, feedOptions } = require("../quickshell")
const recording = require("../recording")
const { copiesOf, measure } = require("../scenes")
const { load, root } = require("../load")

const Game = load("data/Game.js")
const list = JSON.parse(fs.readFileSync(path.join(root, "tests/scenes/scenes.json"), "utf8"))
const source = recording.load(path.join(root, "tests/scenes/scenes.jsonl.gz"))
// The league's scores are for a whole day, not for one game.
const scenes = list.map((scene, i) => ({ ...scene, id: String(source.games[i].id) }))
  .filter(scene => scene.feed !== "scores")

// What the Feed made of every scene: the readings it put up and when, and what it told.
async function watch() {
  const league = await recording.serve(source, { from: source.start, speed: 1 })
  const seen = scenes.map(() => ({ readings: [], told: [] }))
  const longest = Math.max(...scenes.map(scene => copiesOf(source, scene.id, "game").at(-1).came - source.start
    + (scene.delay ?? 25) * 1000))
  const feeds = scenes.map((scene, i) => `
  Feed {
    id: feed${i}
    ${feedOptions(league.base, { cache: "scene" + i,
      settings: { teams: [], games: { [scene.id]: true }, delay: scene.delay ?? 25 } })}
    onUpdated: {
      const game = readings["${scene.id}"]
      if (game) root.say("reading", [${i}, Date.now(), { id: game.id, state: game.state, period: game.period,
        periodType: game.periodType, seconds: game.seconds, taken: game.taken, running: game.running,
        intermission: game.intermission, clock: game.clock, events: game.events }])
    }
    onGoal: (game, sides) => sides.forEach(side => root.say("told", [${i}, "goal", side]))
    onFinished: root.say("told", [${i}, "final"])
    onPowerPlay: (game, side) => root.say("told", [${i}, "powerPlay", side])
    onMoment: (game, kind) => root.say("told", [${i}, "moment", kind])
  }`).join("")
  const shell = run(`${feeds}
  Timer { interval: ${longest + 4000}; running: true; onTriggered: Qt.quit() }`, {
    onSaid: (name, [i, ...value]) => {
      if (name === "told") seen[i].told.push(value)
      else seen[i].readings.push({ now: value[0], game: value[1] })
    }
  })
  const trouble = await shell.exited
  league.stop()
  return { seen, trouble }
}

// The clock as every clock on the screen would have it, on each second.
function secondsOf(readings) {
  const seconds = []
  let i = 0
  for (let now = Math.ceil(readings[0].now / 1000) * 1000; now <= readings.at(-1).now + 1000; now += 1000) {
    while (readings[i + 1]?.now <= now) i++
    const { game } = readings[i]
    seconds.push({ now, game, left: Math.ceil(Game.secondsLeft(game, now) - 0.001) || 0 })
  }
  return seconds
}

// The goals and penalties of a reading, the way measure() looks for them. One is the same as another
// by its place among its team's in the period: the league corrects its time and who it was.
const called = game => game.events.map((e, i) => {
  const left = (e.periodType === "OT" ? 300 : 1200) - e.time.split(":").reduce((m, s) => m * 60 + Number(s), 0)
  const n = game.events.slice(0, i).filter(o => o.kind === e.kind && o.period === e.period && o.team === e.team).length
  return { typeDescKey: e.kind, eventId: [e.period, e.team, n].join(),
    periodDescriptor: { number: e.period }, timeRemaining: `${Math.floor(left / 60)}:${left % 60}` }
})

const clock = left => `${Math.floor(left / 60)}:${String(left % 60).padStart(2, "0")}`

test("every scene, through the real Feed", { timeout: 600000 }, async t => {
  const { seen, trouble } = await watch()
  assert.deepEqual(trouble, [])
  for (const [i, scene] of scenes.entries()) {
    await t.test(scene.name, () => {
      const { readings, told } = seen[i], expected = scene.expect
      assert.ok(readings.length, "came up")
      readings.forEach(({ game }) => { game.called = called(game) })
      const copies = copiesOf(source, scene.id, "game")
        .map(copy => ({ at: copy.at, game: Game.parsePlayByPlay(copy.text) }))
      const { changes, pauses, events } = measure({ seconds: secondsOf(readings), copies }, scene.delay)
      assert.deepEqual(changes, [], "changed while counting")
      // A second either way is down to when a copy came in.
      assert.deepEqual(pauses.filter(p => p.seconds > 2 && !(expected.pauses ?? []).includes(p.left)), [],
        "stopped in mid-play")
      assert.deepEqual(events.filter(e => e.when === "early"), [], "before our clock was there")
      // Each one listed comes up, at its stop. There can be more: offsetting minors aren't listed here
      // until the league makes majors of them, and then they're news.
      const came = events.map(e => `${e.kind} ${e.period} ${clock(e.left)} ${e.when}`)
      for (const event of expected.events ?? []) {
        assert.ok(came.includes(event), `${event}, in ${came}`)
        came.splice(came.indexOf(event), 1)
      }
      assert.ok(came.every(event => event.endsWith("stop")), `after its stop: ${came}`)
      const of = what => told.filter(([kind]) => kind === what).map(([, value]) => value)
      assert.deepEqual(of("goal"), expected.goals ?? [], "each goal once")
      assert.equal(of("final").length, expected.finals ?? 0, "the final once")
      assert.deepEqual(of("powerPlay"), expected.powerPlays ?? [], "each power play once")
      assert.deepEqual(of("moment"), expected.moments ?? [], "each notice once")
    })
  }
})
