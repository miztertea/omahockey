// node tests/replay.js <recording> [--screen] [--stats] [--speed n] [--from minutes] [--minutes n] [--teams CAR,BOS]
//
// Plays a recording from record.js back to the real plugin, as if the NHL were
// sending it now. Offscreen, it's a test: every goal and final in the recording
// has to come up, once. --screen puts the scorebug on the screen, at the speed
// it happened. --stats only sums up how the league published.
//
// Sped up, the game's own clock runs slow: only 1x can judge that.
const { parseArgs } = require("node:util")
const { run, feedOptions } = require("./quickshell")
const { load, serve, highlights, stats } = require("./recording")

const MINUTE = 60000

// options: screen, speed, from and minutes, teams, beat, quiet. True if all
// went as recorded.
async function replay(file, options = {}) {
  const recording = load(file)
  const { screen = false, quiet = false } = options, speed = options.speed || (screen ? 1 : 60)
  const from = recording.start + (options.from || 0) * MINUTE
  const to = options.minutes ? Math.min(recording.end, from + options.minutes * MINUTE) : recording.end
  const everyone = recording.games.flatMap(game => [game.home, game.away])
  const teams = options.teams ? options.teams.toUpperCase().split(",") : everyone
  const league = await serve(recording, { from, speed })

  const seen = []
  const onSaid = (name, { what, period, seconds }) => {
    const at = league.now()
    seen.push({ at, what })
    if (quiet) return
    const { away, home } = recording.games.find(game => what.startsWith(game.id))
    const clock = `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`
    const minutes = ((at - recording.start) / MINUTE).toFixed(1)
    console.log(`+${minutes} min  ${away}@${home} ${what.replace(/^\d+ /, "")}  period ${period}, ${clock} left`)
  }

  const beat = options.beat || Math.max(50, Math.round(10000 / speed))
  const feed = feedOptions(league.base, { beat, settings: { teams }, prefix: screen ? "feed." : "" })
  const shell = run(`
  function see(what, game) {
    say("seen", { what: \`\${game.id} \${what} \${game.away.score}-\${game.home.score}\`,
      period: game.period, seconds: game.seconds })
  }
  ${screen ? "Service" : "Feed"} { id: plugin; ${feed} }
  Connections {
    target: ${screen ? "plugin.feed" : "plugin"}
    function onGoal(game, sides) { sides.forEach(side => root.see("goal " + side, game)) }
    function onFinished(game) { root.see("final", game) }
  }`, { screen, onSaid })

  process.on("SIGINT", shell.stop)
  process.on("SIGTERM", shell.stop)
  // A little longer, for the last copy to be asked for.
  const end = setTimeout(shell.stop, (to - from) / speed + 1500)
  const trouble = await shell.exited
  clearTimeout(end)
  league.stop()
  trouble.forEach(line => console.error(line))
  if (screen) return !trouble.length

  const followed = recording.games.filter(game => teams.includes(game.away) || teams.includes(game.home))
  const expected = highlights(recording, from, to).filter(({ what }) => followed.some(game => what.startsWith(game.id)))
  const late = []
  for (const { at, what } of expected) {
    const i = seen.findIndex(sighting => sighting.what === what)
    if (i < 0) console.error("missed: " + what)
    else late.push((seen.splice(i, 1)[0].at - at) / 1000)
  }
  seen.forEach(({ what }) => console.error("not in the recording: " + what))
  console.log(`${expected.length} goals and finals recorded, ${late.length} seen, ${seen.length} extra`
    + (late.length && speed <= 5 ? `, ${Math.max(...late).toFixed(1)} s late at most` : ""))
  return late.length === expected.length && !seen.length && !trouble.length
}

module.exports = { replay }

if (require.main === module) {
  const { values, positionals: [file] } = parseArgs({
    allowPositionals: true,
    options: {
      screen: { type: "boolean" }, stats: { type: "boolean" }, teams: { type: "string" },
      speed: { type: "string" }, from: { type: "string" }, minutes: { type: "string" }
    }
  })
  if (!file) {
    console.error("usage: node tests/replay.js <recording> [--screen] [--stats] [--speed n] [--from minutes] "
      + "[--minutes n] [--teams CAR,BOS]")
    process.exit(2)
  }
  if (values.stats) {
    stats(load(file)).forEach(line => console.log(line))
  } else {
    const { screen, teams } = values
    const [speed, from, minutes] = [values.speed, values.from, values.minutes].map(Number)
    replay(file, { screen, teams, speed, from, minutes }).then(ok => process.exit(ok ? 0 : 1))
  }
}
