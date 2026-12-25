// node tests/record.test.js
// Records a pretend game that takes seconds, then replays it to the plugin.
const http = require("http"), fs = require("fs"), os = require("os"), path = require("path"), assert = require("assert")
const { spawn } = require("child_process")
const { replay, load, truth } = require("./replay.js")
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "omahockey-rec-"))
process.on("exit", () => fs.rmSync(tmp, { recursive: true, force: true }))

const t0 = Date.now(), P = 1000, day = "2026-12-26"
// A new copy every second. PIT@CAR: goals on copies 4 and 7, over at 12.
// NYI@BOS, at the same time: one on copy 6, over at 13.
const at = () => Math.floor((Date.now() - t0) / P)
const game = (id, away, home, n, as, hs, end) => ({ id, season: 20262027, startTimeUTC: new Date(t0 + 1000).toISOString(), gameState: n >= end ? "FINAL" : n >= 2 ? "LIVE" : "PRE", gameScheduleState: "OK",
  awayTeam: { id: 1, abbrev: away, score: as }, homeTeam: { id: 2, abbrev: home, score: hs },
  periodDescriptor: { number: 3, periodType: "REG" }, clock: { secondsRemaining: 900 - n, running: true } })
const car = n => game(2026020606, "PIT", "CAR", n, n >= 7 ? 1 : 0, n >= 4 ? 1 : 0, 12)
const bos = n => game(2026020602, "NYI", "BOS", n, 0, n >= 6 ? 1 : 0, 13)
let broken = 0
const nhl = http.createServer((q, r) => {
  const n = at(), u = q.url.replace("/v1/", "")
  const o = u === "schedule/now" ? { gameWeek: [{ date: day, games: [car(n), bos(n)] }] } : u === "score/" + day ? { games: [car(n), bos(n)] }
    : u === "gamecenter/2026020606/play-by-play" ? Object.assign(car(n), { plays: [] }) : u === "gamecenter/2026020602/play-by-play" ? Object.assign(bos(n), { plays: [] })
    : u === "standings/now" ? { standings: [] } : null
  if (n === 9 && !broken++) return q.socket.destroy()
  r.writeHead(o ? 200 : 404, { "Cache-Control": "max-age=1", ETag: `"${n}"` }); r.end(o ? JSON.stringify(o) : "")
})
nhl.listen(0, "127.0.0.1", async () => {
  const p = spawn("node", [path.join(__dirname, "record.js"), tmp, "CAR", "bos", "CAR"], { env: Object.assign({}, process.env, { NHL_API: `http://127.0.0.1:${nhl.address().port}/v1/`, TICK: 10 }) })
  let out = ""
  p.stdout.on("data", d => out += d); p.stderr.on("data", d => out += d)
  await new Promise(r => p.on("exit", r))
  nhl.close(); nhl.closeAllConnections()
  assert.match(out, /done: /, out)
  const files = fs.readdirSync(tmp), file = path.join(tmp, files[0])
  assert.equal(files.length, 1); assert.match(files[0], /PIT-CAR-NYI-BOS\.jsonl\.gz$/)
  const rec = load(file), what = truth(rec, 0, Infinity).map(d => d.what).sort()
  assert.deepEqual(what, ["2026020602 final 0-1", "2026020602 goal home 0-1", "2026020606 final 1-1", "2026020606 goal away 1-1", "2026020606 goal home 0-1"])
  assert.ok(Object.values(rec.feeds).flat().some(l => l.error), "a failed look is kept too")
  // Cut off mid-write, it's still good up to there.
  const cut = path.join(tmp, "cut.gz"); fs.writeFileSync(cut, fs.readFileSync(file).subarray(0, -40))
  assert.equal(load(cut).games.length, 2)
  assert.ok(await replay(file, { speed: 1, beat: 500, minutes: 0.26, quiet: true }), "replayed as recorded")
  console.log("record ok")
})
