// node tests/feed.test.js
// Runs the real Feed.qml in its own offscreen Quickshell against a pretend
// NHL with three games on, then again with the NHL gone, from the cache. And
// Director.qml on top of it: with the scorebug up, and put away.
const http = require("http"), fs = require("fs"), os = require("os"), path = require("path"), assert = require("assert")
const { spawn } = require("child_process")
const root = path.join(__dirname, "..")
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "omahockey-"))
process.on("exit", () => fs.rmSync(tmp, { recursive: true, force: true }))

const t0 = Date.now(), H = 3600000, day = "2026-12-26"
const IDS = { car: 2026020001, bos: 2026020002, dal: 2026020003, next: 2026020004 }
const game = (id, away, home, hours, state, as, hs, secs) => ({ id, startTimeUTC: new Date(t0 + hours * H).toISOString(),
  gameState: state, gameScheduleState: "OK", awayTeam: { id: 1, abbrev: away, score: as, sog: 9 }, homeTeam: { id: 2, abbrev: home, score: hs, sog: 9 },
  periodDescriptor: { number: 3, periodType: "REG" }, clock: { secondsRemaining: secs, running: true } })
// CAR scores on the 3rd look and wins on the 8th; BOS scores on its 3rd.
const car = n => game(IDS.car, "NYR", "CAR", -2, n >= 8 ? "FINAL" : "LIVE", 1, n >= 3 ? 3 : 2, 500 - n)
const bos = n => game(IDS.bos, "BOS", "TOR", -2, "LIVE", n >= 3 ? 1 : 0, 0, 500 - n)
const dal = () => game(IDS.dal, "DAL", "STL", -2, "LIVE", 5, 5, 400)

// EDM starts on the 3rd look; VAN's game is ten minutes off.
const edm = n => game(2026020005, "CGY", "EDM", n >= 3 ? 0 : 0.01, n >= 3 ? "LIVE" : "PRE", 0, 0, 1200)
const van = () => game(2026020006, "SEA", "VAN", 1 / 6, "FUT")

const makeServer = hits => http.createServer((req, res) => {
  const u = req.url, n = hits[u] = (hits[u] || 0) + 1
  const json = o => res.end(JSON.stringify(o))
  if (u === "/v1/schedule/now") return json({ nextStartDate: "2027-01-02", gameWeek: [{ date: day, games: [car(1), bos(1), dal(), edm(1), van()] }] })
  if (u === "/v1/schedule/2027-01-02") return json({ gameWeek: [{ date: "2027-01-02", games: [game(IDS.next, "CAR", "BOS", 160, "FUT")] }] })
  if (u === "/v1/standings/now") return json({ standings: [{ seasonId: 20262027, clinchIndicator: "x", teamAbbrev: { default: "CAR" }, wins: 22, losses: 4, otLosses: 3 }] })
  if (u === "/v1/playoff-bracket/2027") return json({ series: [{ seriesLetter: "C", topSeedTeam: { abbrev: "CAR" }, topSeedRankAbbrev: "D1", topSeedWins: 0, bottomSeedTeam: { abbrev: "BUF" }, bottomSeedRankAbbrev: "WC2", bottomSeedWins: 0 }] })
  if (u === `/v1/score/${day}`) return json({ games: [car(1), bos(n), dal(), edm(n), van()] })
  if (u === `/v1/gamecenter/${IDS.car}/play-by-play`) return json(Object.assign(car(n), { plays: [] }))
  if (u === `/v1/gamecenter/${IDS.bos}/play-by-play`) return json(Object.assign(bos(9), { plays: [] }))
  if (u === "/logo/BOS_dark.svg") return res.end("<html>sorry</html>")
  if (/^\/logo\/[A-Z]{3}_dark\.svg$/.test(u)) return res.end("<svg xmlns='http://www.w3.org/2000/svg'/>")
  res.statusCode = 404; res.end()
})

const run = (base, ms, cache, more = "", settings = { teams: ["CAR", "BOS"] }) => new Promise(done => {
  const dir = fs.mkdtempSync(path.join(tmp, "run-"))
  fs.writeFileSync(path.join(dir, "shell.qml"), `
import QtQuick
import Quickshell
import "file://${root}" as App
ShellRoot {
  function say(k, v) { console.log("@@" + JSON.stringify([k, v])) }
  function look(k) { say(k, { current: feed.currentId, active: feed.activeGames.map(g => g.id), next: feed.nextGames.map(g => g.id),
    finals: feed.finals.map(g => g.id), records: feed.records, playoffs: feed.playoffs, logo: feed.logo("CAR"), badLogo: feed.logo("BOS") }) }
  App.Feed {
    id: feed
    settings: (${JSON.stringify(settings)})
    cacheDir: "${tmp}/${cache}"
    api: "${base}/v1/"; logoBase: "${base}/logo/"; protocols: "=http"; beat: 400
    onGoal: (r, sides) => parent.say("goal", [r.id, sides])
    onFinished: r => parent.say("finished", r.id)
    onCurrentIdChanged: parent.say("current", currentId)
  }
  ${more}
  // Completion order between items is undefined: look once all are done.
  Component.onCompleted: Qt.callLater(() => look("start"))
  Timer { interval: ${ms}; running: true; onTriggered: { look("end"); Qt.quit() } }
}`.replace(/parent\.say/g, "root.say").replace("ShellRoot {", "ShellRoot {\n  id: root"))
  const p = spawn("qs", ["-p", dir, "--no-color"], { env: Object.assign({}, process.env, { QT_QPA_PLATFORM: "offscreen" }) })
  const kill = setTimeout(() => p.kill(), ms + 15000)
  let out = ""
  p.stdout.on("data", d => out += d); p.stderr.on("data", d => out += d)
  p.on("exit", () => {
    clearTimeout(kill)
    const said = out.split("\n").filter(l => l.includes("@@")).map(l => JSON.parse(l.slice(l.indexOf("@@") + 2)))
    const get = k => said.filter(s => s[0] === k).map(s => s[1])
    if (!get("end").length || /Error|WARN.*(Feed|League|Model)/.test(out)) { console.error(out); process.exit(1) }
    done(get)
  })
})

const listen = async () => {
  const hits = {}, server = makeServer(hits)
  await new Promise(r => server.listen(0, "127.0.0.1", r))
  return { hits, base: "http://127.0.0.1:" + server.address().port, stop() { server.close(); server.closeAllConnections() } }
}
const S = Object.fromEntries(Object.entries(IDS).map(([k, v]) => [k, String(v)]))
const director = script => `
  function see(k) { say(k, { shown: d.bugShown, live: d.live ? d.live.id : "", score: d.live ? d.live.home.score : -1, alert: d.listAlert, board: d.board.length }) }
  App.Director {
    id: d
    feed: feed; finalHold: 1500
    onBugShownChanged: { root.say("bug", bugShown); ${script} }
    onCelebrate: (side, big, both) => { root.say("celebrate", [side, big]); root.see("atGoal") }
    onCelebrateWin: (side, abbrev) => { root.say("win", [side, abbrev]); root.see("atWin") }
    onNotice: (kind, g, side) => root.say("notice", [kind, String(g.id), side].join(" "))
    onListAlertChanged: if (listAlert) root.say("alert", live.id)
  }
  Timer { interval: 8500; running: true; onTriggered: see("late") }`

async function feedTest() {
  const s = await listen()
  let get = await run(s.base, 9000, "cache dir")
  assert.deepEqual(get("current").filter(Boolean), [S.car, S.bos], "the top team, then the next one on")
  assert.deepEqual(get("goal").map(String).sort(), [[S.car, "home"], [S.bos, "away"]].map(String).sort(), "each goal once")
  assert.deepEqual(get("finished"), [S.car])
  const end = get("end")[0]
  assert.deepEqual(end.active, [S.bos]); assert.deepEqual(end.next, [S.next]); assert.deepEqual(end.finals, [S.car])
  assert.deepEqual(end.records, { CAR: "22-4-3" })
  const cup = { year: 2027, clinched: ["CAR"], over: false, series: { C: [{ abbrev: "CAR", seed: "M1", wins: 0 }, { abbrev: "BUF", seed: "WC2", wins: 0 }] } }
  assert.deepEqual(end.playoffs, cup)
  assert.ok(end.logo.startsWith("file://") && end.logo.includes("cache%20dir"), end.logo)
  assert.ok(end.badLogo.startsWith("http"), "a page that isn't a logo is not kept")
  assert.ok(!s.hits[`/v1/gamecenter/${IDS.dal}/play-by-play`], "untracked games aren't fetched")
  s.stop()

  get = await run(s.base, 1500, "cache dir")
  const start = get("start")[0]
  assert.deepEqual(start.next, [S.next], "the next game shows before any request")
  assert.deepEqual(start.records, { CAR: "22-4-3" })
  assert.deepEqual(start.playoffs, cup, "the bracket too")
  assert.deepEqual(get("goal"), []); assert.deepEqual(get("end")[0].next, [S.next])
  assert.ok(get("end")[0].logo.startsWith("file://"), "logos offline")
  console.log("feed ok")
}

// Up from puck drop to the horn, then on to the other game.
async function watching() {
  const s = await listen()
  const get = await run(s.base, 9000, "watching", director(""))
  s.stop()
  assert.deepEqual(get("bug"), [true], "comes up once and stays")
  assert.deepEqual(get("celebrate"), [["home", true]], "only the goal in the game shown")
  assert.equal(get("atGoal")[0].score, 3, "the score is up by the time it's celebrated")
  assert.deepEqual(get("alert"), [S.car], "Boston's goal marks the button, and doesn't switch games")
  assert.deepEqual(get("win"), [["home", "CAR"]])
  assert.equal(get("atWin")[0].live, S.car, "the finished game stays up for its win")
  const late = get("late")[0]
  assert.deepEqual([late.shown, late.live], [true, S.bos], "then the next game on")
  console.log("watching ok")
}

// Put away as soon as it comes up: back for the favorite's goal and win only.
async function away() {
  const s = await listen()
  const get = await run(s.base, 9000, "away", director("if (bugShown && !d.put) { d.put = true; Qt.callLater(d.toggle) }").replace("id: d\n", "id: d\n    property bool put: false\n"))
  s.stop()
  assert.deepEqual(get("celebrate"), [["home", true]])
  assert.deepEqual(get("win"), [["home", "CAR"]])
  assert.deepEqual(get("bug").slice(0, 3), [true, false, true], "put away, back for the goal")
  assert.equal(get("late")[0].shown, false, "and gone after the win, not on to another game")
  console.log("away ok")
}

// Each kind once, for favorites only; and none unless they're on.
async function notices() {
  const s = await listen(), s2 = await listen()
  const teams = ["CAR", "BOS", "EDM", "VAN", "TOR"], on = { teams, favorites: ["CAR", "EDM", "VAN", "TOR"], notifications: true, notifyAgainst: true }
  const [get, off] = await Promise.all([run(s.base, 9000, "notices", director(""), on),
    run(s2.base, 9000, "quiet", director(""), Object.assign({}, on, { notifications: false }))])
  s.stop(); s2.stop()
  assert.deepEqual(get("notice").sort(), ["against 2026020002 away", "final 2026020001 home", "goal 2026020001 home",
    "soon 2026020005 ", "soon 2026020006 ", "start 2026020005 "])
  assert.deepEqual(off("notice"), [])
  console.log("notices ok")
}

// A league that publishes every 2 seconds and says so, and hands out the old
// copy for a moment after each change: every copy is seen, soon, without
// asking much more often than that. A clock is as old as its copy.
async function cadence() {
  const P = 2000, seen = {}, asked = []
  const server = http.createServer((req, res) => {
    if (req.url === "/v1/schedule/now") return res.end(JSON.stringify({ gameWeek: [{ date: day, games: [car(1)] }] }))
    if (!req.url.endsWith("/play-by-play")) { res.statusCode = 404; return res.end() }
    const t = Date.now(), old = t % P < 50 && asked.length > 0, n = Math.floor(t / P) - (old ? 1 : 0)
    asked.push(n)
    const age = old ? 0 : Math.floor((t % P) / 1000)
    res.writeHead(200, Object.assign({ "Cache-Control": "no-transform, max-age=1, s-maxage=1", ETag: `W/"${n}"` }, age ? { Age: age } : {}))
    res.end(JSON.stringify(Object.assign(game(IDS.car, "NYR", "CAR", -2, "LIVE", 0, n % 90, 900), { plays: [] })))
  })
  await new Promise(r => server.listen(0, "127.0.0.1", r))
  const get = await run("http://127.0.0.1:" + server.address().port, 9000, "cadence",
    'Connections { target: feed; function onUpdated() { var r = feed.readings["' + IDS.car + '"]; if (r) root.say("copy", [r.home.score, Date.now(), Date.now() - r.taken]) } }')
  server.close(); server.closeAllConnections()
  // One that calls everything out of date isn't asked over and over.
  let hurried = 0
  const rude = http.createServer((req, res) => {
    if (req.url === "/v1/schedule/now") return res.end(JSON.stringify({ gameWeek: [{ date: day, games: [car(1)] }] }))
    if (req.url.endsWith("/play-by-play")) hurried++
    res.writeHead(200, { "Cache-Control": "max-age=0", ETag: '"same"' }); res.end(JSON.stringify(Object.assign(car(1), { plays: [] })))
  })
  await new Promise(r => rude.listen(0, "127.0.0.1", r))
  await run("http://127.0.0.1:" + rude.address().port, 4000, "rude")
  rude.close(); rude.closeAllConnections()
  assert.ok(hurried >= 2 && hurried <= 9, "asked " + hurried + " times in 4 seconds")
  const copies = get("copy"), scores = copies.map(c => c[0])
  assert.ok(copies.length >= 4, "copies seen: " + copies.length)
  scores.slice(1).forEach((s, i) => assert.equal(s, (scores[i] + 1) % 90, "none missed, none twice: " + scores))
  copies.slice(1).forEach(c => assert.ok(c[1] % P < 1400, "late by " + c[1] % P))
  copies.forEach(c => assert.ok(c[2] < 1100 && (c[1] % P < 1000 || c[2] >= 900), "aged " + c))
  assert.ok(asked.length <= copies.length * 2 + 1, asked.length + " requests for " + copies.length)
  console.log("cadence ok (" + asked.length + " requests for " + copies.length + " copies)")
}

Promise.all([feedTest(), watching(), away(), notices(), cadence()]).catch(e => { console.error(e); process.exit(1) })
