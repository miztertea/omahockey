// node tests/feed.test.js
// Runs the real Feed.qml in its own offscreen Quickshell against a pretend
// NHL with three games on, then again with the NHL gone, from the cache.
const http = require("http"), fs = require("fs"), os = require("os"), path = require("path"), assert = require("assert")
const { spawn } = require("child_process")
const root = path.join(__dirname, "..")
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "omahockey-"))
process.on("exit", () => fs.rmSync(tmp, { recursive: true, force: true }))

const t0 = Date.now(), H = 3600000, day = "2026-12-26"
const IDS = { car: 2026020001, bos: 2026020002, dal: 2026020003, next: 2026020004 }
const hits = {}
const game = (id, away, home, hours, state, as, hs, secs) => ({ id, startTimeUTC: new Date(t0 + hours * H).toISOString(),
  gameState: state, gameScheduleState: "OK", awayTeam: { id: 1, abbrev: away, score: as, sog: 9 }, homeTeam: { id: 2, abbrev: home, score: hs, sog: 9 },
  periodDescriptor: { number: 3, periodType: "REG" }, clock: { secondsRemaining: secs, running: true } })
// CAR scores on the 3rd look and wins on the 8th; BOS scores on its 3rd.
const car = n => game(IDS.car, "NYR", "CAR", -2, n >= 8 ? "FINAL" : "LIVE", 1, n >= 3 ? 3 : 2, 500 - n)
const bos = n => game(IDS.bos, "BOS", "TOR", -2, "LIVE", n >= 3 ? 1 : 0, 0, 500 - n)
const dal = () => game(IDS.dal, "DAL", "STL", -2, "LIVE", 5, 5, 400)

const server = http.createServer((req, res) => {
  const u = req.url, n = hits[u] = (hits[u] || 0) + 1
  const json = o => res.end(JSON.stringify(o))
  if (u === "/v1/schedule/now") return json({ nextStartDate: "2027-01-02", gameWeek: [{ date: day, games: [car(1), bos(1), dal()] }] })
  if (u === "/v1/schedule/2027-01-02") return json({ gameWeek: [{ date: "2027-01-02", games: [game(IDS.next, "CAR", "BOS", 160, "FUT")] }] })
  if (u === "/v1/standings/now") return json({ standings: [{ teamAbbrev: { default: "CAR" }, wins: 22, losses: 4, otLosses: 3 }] })
  if (u === `/v1/score/${day}`) return json({ games: [car(1), bos(n), dal()] })
  if (u === `/v1/gamecenter/${IDS.car}/play-by-play`) return json(Object.assign(car(n), { plays: [] }))
  if (u === `/v1/gamecenter/${IDS.bos}/play-by-play`) return json(Object.assign(bos(9), { plays: [] }))
  if (u === "/logo/BOS_dark.svg") return res.end("<html>sorry</html>")
  if (/^\/logo\/[A-Z]{3}_dark\.svg$/.test(u)) return res.end("<svg xmlns='http://www.w3.org/2000/svg'/>")
  res.statusCode = 404; res.end()
})

const run = (base, ms) => new Promise(done => {
  const dir = fs.mkdtempSync(path.join(tmp, "run-"))
  fs.writeFileSync(path.join(dir, "shell.qml"), `
import QtQuick
import Quickshell
import "file://${root}" as App
ShellRoot {
  function say(k, v) { console.log("@@" + JSON.stringify([k, v])) }
  function look(k) { say(k, { current: feed.currentId, active: feed.activeGames.map(g => g.id), next: feed.nextGames.map(g => g.id),
    finals: feed.finals.map(g => g.id), records: feed.records, logo: feed.logo("CAR"), badLogo: feed.logo("BOS") }) }
  App.Feed {
    id: feed
    settings: ({ teams: ["CAR", "BOS"] })
    cacheDir: "${tmp}/cache dir"
    api: "${base}/v1/"; logoBase: "${base}/logo/"; protocols: "=http"; beat: 400
    onGoal: (r, sides) => parent.say("goal", [r.id, sides])
    onFinished: r => parent.say("finished", r.id)
    onCurrentIdChanged: parent.say("current", currentId)
  }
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

server.listen(0, "127.0.0.1", async () => {
  const base = "http://127.0.0.1:" + server.address().port
  const S = Object.fromEntries(Object.entries(IDS).map(([k, v]) => [k, String(v)]))
  let get = await run(base, 9000)
  assert.deepEqual(get("current").filter(Boolean), [S.car, S.bos], "the top team, then the next one on")
  assert.deepEqual(get("goal").map(String).sort(), [[S.car, "home"], [S.bos, "away"]].map(String).sort(), "each goal once")
  assert.deepEqual(get("finished"), [S.car])
  const end = get("end")[0]
  assert.deepEqual(end.active, [S.bos]); assert.deepEqual(end.next, [S.next]); assert.deepEqual(end.finals, [S.car])
  assert.deepEqual(end.records, { CAR: "22-4-3" })
  assert.ok(end.logo.startsWith("file://") && end.logo.includes("cache%20dir"), end.logo)
  assert.ok(end.badLogo.startsWith("http"), "a page that isn't a logo is not kept")
  assert.ok(!hits[`/v1/gamecenter/${IDS.dal}/play-by-play`], "untracked games aren't fetched")
  server.close(); server.closeAllConnections()

  get = await run(base, 1500)
  const start = get("start")[0]
  assert.deepEqual(start.next, [S.next], "the next game shows before any request")
  assert.deepEqual(start.records, { CAR: "22-4-3" })
  assert.deepEqual(get("goal"), []); assert.deepEqual(get("end")[0].next, [S.next])
  assert.ok(get("end")[0].logo.startsWith("file://"), "logos offline")
  console.log("feed ok")
})
