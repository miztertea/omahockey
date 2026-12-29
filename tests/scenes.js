// node tests/scenes.js <recording> [delay]...
//
// Plays the copies in a recording the way Feed.qml does, in pretend time, and writes down what the clock and
// the scorebug showed every second. Then it measures that against how the game really went, which is known
// afterwards. For tests/unit/scenes.test.js, and by hand for a whole recording.
const { load } = require("./load")
const recording = require("./recording")

const Game = load("data/Game.js"), Reply = load("data/Reply.js")
const SECOND = 1000, LAST = 30 * SECOND
const isPlaying = game => Game.isLive(game.state) && !game.intermission

// Each copy of a game as it came in: { came, at, text }, at being when it was published.
function copiesOf({ feeds }, id, feed) {
  const path = Object.keys(feeds).find(path => feed === "game" ? path === `gamecenter/${id}/play-by-play`
    : path.startsWith("score/") && feeds[path].some(look => look.body?.includes(String(id))))
  const copies = []
  let tag = null
  for (const look of feeds[path] ?? []) {
    if (look.status !== 200) continue
    const headers = [look.h.age || "", look.h["cache-control"], look.h.etag].join("|")
    const reply = Reply.parse(look.body + "\n" + headers, look.at)
    if (reply.tag === tag) continue
    tag = reply.tag
    copies.push({ came: look.at, at: reply.at, text: reply.body })
  }
  return copies
}

function parse(copy, id, feed) {
  if (feed === "scores") return Game.parseScores(copy.text).find(game => game.id === String(id))
  const game = Game.parsePlayByPlay(copy.text)
  // For measuring: every goal and penalty, offsetting ones too.
  game.called = JSON.parse(copy.text).plays.filter(play => ["goal", "penalty"].includes(play.typeDescKey)
    && play.periodDescriptor.periodType !== "SO")
  return game
}

// ---- As the Feed does ------------------------------------------------------

// The game through the plugin's own functions: { now, game, left } for each second.
function play(source, id, { delay = 25, feed = "game" } = {}) {
  const copies = copiesOf(source, id, feed), wait = delay * SECOND
  let shown = null, waiting = [], next = 0, tape = []
  const put = (game, now) => {
    game.clock = Game.plan(tape, shown, game, wait, now)
    Game.smoothPenalty(shown, game, now)
    game.powerPlay = Game.powerPlay(shown, game)
    if (Game.isPowerPlayOver(game)) game.situation = null
    shown = game
  }
  const seconds = []
  const from = Math.ceil(copies[0].came / SECOND) * SECOND, until = copies.at(-1).came + wait + LAST
  for (let now = from; now <= until; now += SECOND) {
    let isNew = false
    for (; next < copies.length && copies[next].came <= now; next++) {
      const game = parse(copies[next], id, feed)
      Object.assign(game, { feed, taken: copies[next].at + wait })
      Game.holdOvertime(waiting.at(-1) ?? shown, game)
      if (isPlaying(game)) tape = Game.addReading(tape, game, copies[next].at)
      if (shown) waiting.push(game)
      else put(game, now)
      isNew = true
    }
    if (isNew && waiting.length) shown = { ...shown, clock: Game.plan(tape, shown, shown, wait, now) }
    const due = waiting.filter(game => Game.isDue(game, shown, now))
    waiting = waiting.filter(game => !due.some(up => game.taken <= up.taken))
    for (const game of due) put(game, now)
    seconds.push({ now, game: shown, left: Math.ceil(Game.secondsLeft(shown, now) - 0.001) || 0 })
  }
  return { seconds, copies: copies.map(copy => ({ at: copy.at, game: parse(copy, id, feed) })) }
}

// ---- How it really went ----------------------------------------------------

const lengthOf = game => game.periodType === "OT" && game.id.slice(4, 6) !== "03" ? 300 : 1200

// By period: what was left at each stop, and each stretch of play between two, as { from, to, zero }:
// the clock read zero - time in it.
function truthOf(copies) {
  const periods = {}
  for (const { at, game } of copies.filter(copy => isPlaying(copy.game))) {
    const period = periods[game.period] ??= { length: lengthOf(game), stops: [0], whistles: [], running: [] }
    if (game.whistles?.length) period.whistles = game.whistles
    if (game.running) period.running.push({ at: at / SECOND, left: game.seconds })
    else period.stops.push(game.seconds)
  }
  for (const period of Object.values(periods)) {
    period.stops = [...new Set([period.length, ...period.whistles, ...period.stops])].sort((a, b) => b - a)
    const stretches = new Map()
    for (const { at, left } of period.running) {
      // At a stop's own time it's anybody's guess which side of it.
      if (period.stops.some(stop => Math.abs(stop - left) <= 2)) continue
      const from = period.stops.findLast(stop => stop > left), to = period.stops.find(stop => stop < left) ?? 0
      const stretch = stretches.get(from) ?? stretches.set(from, { from, to, zero: Infinity, n: 0 }).get(from)
      stretch.zero = Math.min(stretch.zero, at + left)
      stretch.n++
    }
    period.stretches = [...stretches.values()].filter(stretch => stretch.n > 1)
  }
  return periods
}

// ---- What was seen ---------------------------------------------------------

// From the seconds of play(): changes while the clock was counting, stands in mid-play, corrections,
// each goal and penalty against its stop, and how far behind play it was.
function measure({ seconds, copies }, delay = 25) {
  const truth = truthOf(copies)
  const isStop = (period, left) => !!truth[period]?.stops.some(stop => Math.abs(stop - left) <= 2)
  const changes = [], pauses = [], corrections = [], stands = [], lag = []
  let counting = false, pause = 0, longest = 0, stood = 0
  seconds.forEach(({ now, game, left }, i) => {
    const before = seconds[i - 1], later = seconds[i + 1]
    const same = before && isPlaying(game) && isPlaying(before.game) && game.period === before.game.period
    const step = same ? before.left - left : null
    const to = isPlaying(game) && truth[game.period]?.stretches
      .find(s => s.zero - now / SECOND + delay < s.from && s.zero - now / SECOND + delay > s.to)
    if (to) lag.push(left - (to.zero - now / SECOND + delay))
    stood = to && step === 0 ? stood + 1 : 0
    longest = Math.max(longest, stood)
    if (step !== null && step !== 0 && step !== 1) {
      const change = { at: i, period: game.period, from: before.left, to: left }
      // Back to a whistle it ran past, and standing there, is a correction like any other.
      if (counting && !(isStop(game.period, left) && later?.left === left)) changes.push(change)
      else corrections.push(change)
    }
    const isPaused = step === 0 && !isStop(game.period, left)
    if (isPaused && !pause) pauses.push({ at: i, period: game.period, left })
    pause = isPaused ? pause + 1 : 0
    if (isPaused) pauses.at(-1).seconds = pause
    counting = step === 1
    if (step === 0 && isStop(game.period, left) && stands.at(-1) !== left) stands.push(left)
  })
  return { changes, pauses, corrections, stands, events: eventsOf(seconds), lag: lag.sort((a, b) => a - b), longest }
}

// Every goal and penalty that came up: before its stop ("early"), during it, or after ("late").
function eventsOf(seconds) {
  const known = new Set(seconds[0]?.game.called?.map(p => p.typeDescKey + p.eventId)), found = []
  seconds.forEach(({ game }, i) => {
    for (const play of game.called ?? []) {
      const key = play.typeDescKey + play.eventId
      if (known.has(key)) continue
      known.add(key)
      const period = play.periodDescriptor.number
      const [minutes, secs] = play.timeRemaining.split(":").map(Number), left = minutes * 60 + secs
      // What was over before the first look isn't news, even if the league only lists it later.
      const first = seconds[0]
      if (period < first.game.period || period === first.game.period && left > first.left + 2) continue
      const index = test => seconds.findIndex(s => isPlaying(s.game) && s.game.period === period && test(s.left))
      const reached = index(shown => shown <= left + 2), passed = index(shown => shown < left - 2)
      const when = reached >= 0 && i < reached - 1 ? "early" : passed >= 0 && i > passed ? "late" : "stop"
      found.push({ at: i, kind: play.typeDescKey, period, left, when,
        wait: reached < 0 ? 0 : i - reached, after: passed < 0 ? 0 : i - passed })
    }
  })
  return found
}

// Goals, finals and the rest there is to tell, as they came up, by the readings on the screen.
function announced(seconds) {
  const found = { goals: [], finals: 0, powerPlays: [], situations: [], moments: [] }
  seconds.forEach(({ game }, i) => {
    const before = seconds[i - 1]?.game, kind = game.situation?.kind ?? ""
    if (kind !== (found.situations.at(-1) ?? "")) found.situations.push(kind)
    if (!before || before === game) return
    for (const side of Game.goalsBetween(before, game)) found.goals.push(side)
    if (!Game.isFinal(before.state) && Game.isFinal(game.state)) found.finals++
    const side = Game.wentOnPowerPlay(before, game)
    if (side) found.powerPlays.push(side)
    for (const { kind } of Game.moments(before, game)) found.moments.push(kind)
  })
  return found
}

module.exports = { copiesOf, play, measure, truthOf, announced }

// A whole recording, as a table: a line for each delay, and one for each kind of event.
function report(file, delays) {
  const source = recording.load(file)
  for (const delay of delays) {
    const all = source.games.map(({ id }) => measure(play(source, id, { delay }), delay))
    const join = key => all.flatMap(one => one[key])
    const corrections = join("corrections"), sizes = corrections.map(c => Math.abs(c.to - c.from)).sort((a, b) => a - b)
    const lag = join("lag").sort((a, b) => a - b), pct = part => Math.round(lag[Math.floor((lag.length - 1) * part)])
    const pauses = join("pauses")
    console.log(`delay ${delay} | changes while counting ${join("changes").length} | corrections ${sizes.length} `
      + `(up ${corrections.filter(c => c.to > c.from).length}) median ${sizes[sizes.length >> 1] ?? 0} `
      + `max ${sizes.at(-1) ?? 0} | mid-play pauses ${pauses.length} = ${pauses.reduce((n, p) => n + p.seconds, 0)}s | `
      + `behind p50 ${pct(0.5)} p90 ${pct(0.9)} max ${pct(1)} | longest stand in play `
      + `${Math.max(...all.map(one => one.longest))}s`)
    for (const kind of ["goal", "penalty"]) {
      const events = join("events").filter(event => event.kind === kind)
      const of = when => events.filter(event => event.when === when)
      const waits = of("stop").map(event => event.wait).sort((a, b) => a - b)
      console.log(`   ${kind}: ${events.length}, early ${of("early").length}, at its stop ${of("stop").length}, `
        + `late ${of("late").length} [${of("late").map(event => event.after)}], wait at stop median `
        + `${waits[waits.length >> 1]} max ${waits.at(-1)}`)
    }
  }
}

if (require.main === module) {
  const [file, ...delays] = process.argv.slice(2)
  if (!file) {
    console.error("usage: node tests/scenes.js <recording> [delay]...")
    process.exit(2)
  }
  report(file, delays.length ? delays.map(Number) : [25])
}
