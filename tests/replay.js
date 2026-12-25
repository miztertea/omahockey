// node tests/replay.js <recording> [--screen] [--speed 60] [--from 0] [--minutes n] [--teams CAR,BOS]
// Plays a recording from record.js back to the real plugin, as if the NHL were
// sending it now. Offscreen, it's a test: every goal and final in the
// recording has to come up, once. --screen puts the scorebug on the screen, at
// the speed it happened. --from is in minutes. --stats only sums up how the
// league published.
// Sped up, the game's own clock runs slow: only 1x can judge that.
const fs = require("fs"), os = require("os"), path = require("path"), http = require("http"), zlib = require("zlib")
const { spawn } = require("child_process")
const root = path.join(__dirname, "..")

function load(file) {
  // One that was cut off mid-line is good up to there.
  const text = zlib.gunzipSync(fs.readFileSync(file), { finishFlush: zlib.constants.Z_SYNC_FLUSH }).toString()
  const lines = []
  text.split("\n").forEach(l => { try { if (l) lines.push(JSON.parse(l)) } catch (e) {} })
  const head = lines.shift(), feeds = {}
  lines.forEach(l => {
    const list = feeds[l.path] = feeds[l.path] || []
    if (l.status !== 200 && l.status !== undefined && l.body === undefined) l.body = ""
    if (l.status === 200 && l.body === undefined) { const p = list.findLast(p => p.status === 200); if (!p) return; l.body = p.body }
    l.at = l.t + (l.ms || 0)
    list.push(l)
  })
  return { games: head.games, feeds, start: lines[0].t, end: lines[lines.length - 1].t }
}

const maxAge = l => { const m = /max-age=(\d+)/.exec(l.h && l.h["cache-control"] || ""); return m ? Number(m[1]) : -1 }

// The league, as it was. Copies come out when they were first seen; between
// looks, a copy has aged by the time since.
function serve(rec, opts) {
  const speed = opts.speed, from = rec.start + opts.from * 60000, zero = Date.now()
  const clock = () => from + (Date.now() - zero) * speed
  const hits = {}
  const server = http.createServer((q, r) => {
    const logo = /^\/logo\/([A-Z]{3})_dark\.svg$/.exec(q.url), feed = q.url.replace(/^\/v1\//, "")
    if (logo) return fs.readFile(path.join(os.homedir(), ".cache/omarchy/miztertea.omahockey/logos", logo[1] + ".svg"), (e, b) => { r.statusCode = e ? 404 : 200; r.end(b) })
    hits[feed] = (hits[feed] || 0) + 1
    const t = clock(), list = rec.feeds[feed] || []
    // Something asked for before it was first saved gets that first copy.
    const l = list.findLast(l => l.at <= t) || list[0]
    if (!l) { r.statusCode = 404; return r.end() }
    if (l.error) return q.socket.destroy()
    const most = maxAge(l), age = (Number(l.h.age) || 0) + Math.max(0, t - l.at) / 1000, h = {}
    if (l.h.etag) h.etag = l.h.etag
    if (most >= 0) h["cache-control"] = "max-age=" + Math.round(Math.max(0, most / speed))
    if (Math.floor(age / speed)) h.age = Math.floor(age / speed)
    r.writeHead(l.status, h)
    // Start times move along, for what goes by the time of day.
    r.end(l.body.replace(/("startTimeUTC":\s*")([^"]+)/g, (m, a, s) => a + new Date(zero + (Date.parse(s) - from) / speed).toISOString()))
  })
  return new Promise(ok => server.listen(0, "127.0.0.1", () => ok({
    base: "http://127.0.0.1:" + server.address().port, hits, clock, stop() { server.close(); server.closeAllConnections() } })))
}

// What there was to see: each time a score went up, and each final.
function truth(rec, from, to) {
  const out = []
  rec.games.forEach(g => {
    let prev = null
    ;(rec.feeds[`gamecenter/${g.id}/play-by-play`] || []).filter(l => l.status === 200 && l.at <= to).forEach(l => {
      const j = JSON.parse(l.body), now = { away: j.awayTeam.score || 0, home: j.homeTeam.score || 0, over: /^(OFF|FINAL)$/.test(j.gameState), so: (j.periodDescriptor || {}).periodType === "SO" }
      if (prev && l.at > from) {
        ["away", "home"].forEach(s => { if (now[s] > prev[s] && !now.so) out.push({ at: l.at, what: `${g.id} goal ${s} ${now.away}-${now.home}` }) })
        if (now.over && !prev.over) out.push({ at: l.at, what: `${g.id} final ${now.away}-${now.home}` })
      }
      prev = now
    })
  })
  return out
}

function stats(rec) {
  Object.entries(rec.feeds).forEach(([feed, list]) => {
    const good = list.filter(l => l.status === 200), tags = [], waits = []
    good.forEach((l, i) => {
      const p = good[i - 1]
      if (!p || p.h.etag !== l.h.etag) { tags.push(l); if (p) waits.push(l.t - (p.at + 1000 * Math.max(0, maxAge(p) - (Number(p.h.age) || 0)))) }
    })
    const gaps = tags.slice(1).map((l, i) => Math.round((l.at - tags[i].at) / 1000)).sort((a, b) => a - b)
    const mid = a => a.length ? a[a.length >> 1] : "-"
    console.log(`${feed}: ${list.length} looks, ${list.length - good.length} failed, ${tags.length} copies, ${new Set(good.map(l => l.body)).size} different; ` +
      `${mid(gaps)} s apart (${gaps[0]}-${gaps[gaps.length - 1]}), seen ${mid(waits.sort((a, b) => a - b))} ms after it was due`)
  })
}

async function replay(file, opts) {
  const rec = load(file)
  if (opts.stats) { stats(rec); return true }
  opts = Object.assign({ speed: opts.screen ? 1 : 60, from: 0 }, opts)
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "omahockey-replay-")), app = path.join(tmp, "app")
  process.on("exit", () => fs.rmSync(tmp, { recursive: true, force: true }))
  const from = rec.start + opts.from * 60000, to = opts.minutes ? Math.min(rec.end, from + opts.minutes * 60000) : rec.end
  const teams = opts.teams || rec.games.flatMap(g => [g.home, g.away]).join(",")
  const s = await serve(rec, opts), run = path.join(tmp, "run")
  // A copy of the plugin that asks us in place of the NHL.
  fs.cpSync(root, app, { recursive: true, filter: f => !/\/(\.git|recordings|tests)$/.test(f) })
  const swap = [[/(property string api: ).*/, `$1"${s.base}/v1/"`], [/(property string logoBase: ).*/, `$1"${s.base}/logo/"`], [/(property string protocols: ).*/, '$1"=http"'],
    [/(property int beat: ).*/, "$1" + (opts.beat || Math.max(50, Math.round(10000 / opts.speed)))], [/(property string cacheDir: )[^\n]*\n[^\n]*/, `$1"${tmp}/cache"`]]
  let feed = fs.readFileSync(path.join(app, "Feed.qml"), "utf8")
  swap.forEach(([a, b]) => { if (!a.test(feed)) throw new Error("Feed.qml has changed: no " + a); feed = feed.replace(a, b) })
  fs.writeFileSync(path.join(app, "Feed.qml"), feed)
  const shell = path.join(process.env.OMARCHY_PATH || "/usr/share/omarchy", "shell")
  fs.mkdirSync(run)
  if (opts.screen) fs.readdirSync(shell).filter(f => f !== "shell.qml").forEach(f => fs.symlinkSync(path.join(shell, f), path.join(run, f)))
  const settings = JSON.stringify(Object.assign({ teams }, opts.settings))
  fs.writeFileSync(path.join(run, "shell.qml"), `import QtQuick
import Quickshell
import "file://${app}" as App
ShellRoot { id: root
  function say(what, g) { console.log("@@" + JSON.stringify([Date.now(), g.id + " " + what + " " + g.away.score + "-" + g.home.score, g.period, g.seconds])) }
  App.${opts.screen ? "Service { id: service; " : "Feed { id: feed; "}settings: (${settings}) }
  Connections { target: ${opts.screen ? "service.feed" : "feed"}
    function onGoal(g, sides) { sides.forEach(s => root.say("goal " + s, g)) }
    function onFinished(g) { root.say("final", g) } } }`)
  const p = spawn("qs", ["-p", run, "--no-color"], { env: Object.assign({}, process.env, opts.screen ? {} : { QT_QPA_PLATFORM: "offscreen" }) })
  const seen = []
  let log = "", rest = ""
  const hear = d => {
    const lines = (rest + d).split("\n"); rest = lines.pop()
    lines.forEach(l => {
      if (!l.includes("@@")) { log += l + "\n"; return }
      const [t, what, period, secs] = JSON.parse(l.slice(l.indexOf("@@") + 2)), at = from + (t - s.zero) * opts.speed
      seen.push({ at, what })
      const g = rec.games.find(g => what.startsWith(g.id))
      if (!opts.quiet) console.log(`+${((at - rec.start) / 60000).toFixed(1)} min  ${g ? g.away + "@" + g.home : "?"} ${what.replace(/^\d+ /, "")}  period ${period}, ${Math.floor(secs / 60)}:${String(secs % 60).padStart(2, "0")} left`)
    })
  }
  s.zero = Date.now() - (s.clock() - from) / opts.speed
  p.stdout.on("data", hear); p.stderr.on("data", hear)
  const stop = () => p.kill()
  process.on("SIGINT", stop); process.on("SIGTERM", stop)
  // A little longer, for the last copy to be asked for.
  const end = setTimeout(stop, (to - from) / opts.speed + 1500)
  await new Promise(r => p.on("exit", r))
  clearTimeout(end); s.stop()
  const bad = log.split("\n").filter(l => /ERROR|Error:|WARN.*(Feed|League|Model|Director)|Cannot /.test(l))
  if (opts.screen) { bad.forEach(l => console.error(l)); return !bad.length }

  const list = teams.toUpperCase().split(/[ ,]+/)
  const due = truth(rec, from, to).filter(d => rec.games.some(g => d.what.startsWith(g.id) && (list.includes(g.away) || list.includes(g.home))))
  const left = seen.slice(), missed = [], late = []
  due.forEach(d => { const i = left.findIndex(x => x.what === d.what); if (i < 0) missed.push(d.what); else late.push((left.splice(i, 1)[0].at - d.at) / 1000) })
  missed.forEach(w => console.error("missed: " + w)); left.forEach(x => console.error("not in the recording: " + x.what)); bad.forEach(l => console.error(l))
  console.log(`${due.length} goals and finals recorded, ${late.length} seen, ${left.length} extra` + (late.length && opts.speed <= 5 ? `, ${Math.max(...late).toFixed(1)} s late at most` : ""))
  return !missed.length && !left.length && !bad.length
}

module.exports = { replay, load, truth }
if (require.main === module) {
  const a = process.argv.slice(2), opts = {}
  const file = a.shift()
  for (let k; (k = a.shift());) {
    if (k === "--screen" || k === "--stats") opts[k.slice(2)] = true
    else if (/^--(speed|from|minutes)$/.test(k) && Number(a[0]) >= 0) opts[k.slice(2)] = Number(a.shift())
    else if (k === "--teams" && a[0]) opts.teams = a.shift()
    else { console.error("what is " + k + "?"); process.exit(2) }
  }
  if (!file) { console.error("usage: node tests/replay.js <recording> [--screen] [--stats] [--speed n] [--from minutes] [--minutes n] [--teams CAR,BOS]"); process.exit(2) }
  replay(file, opts).then(ok => process.exit(ok ? 0 : 1), e => { console.error(e); process.exit(1) })
}
