// Records a pretend evening that takes seconds, then replays it to the plugin.
const test = require("node:test"), assert = require("node:assert/strict")
const fs = require("node:fs"), http = require("node:http"), path = require("node:path")
const { spawn } = require("node:child_process")
const { scratch } = require("../quickshell")
const { load, highlights } = require("../recording")
const { replay } = require("../replay")

const PIT_CAR = 2026020606, NYI_BOS = 2026020602, day = "2026-12-26"

// A new copy every second. PIT@CAR has goals on copies 4 and 7, and is over at
// 12. NYI@BOS, at the same time, has one on copy 6 and is over at 13.
function league() {
  const t0 = Date.now()
  const game = (id, away, home, n, awayScore, homeScore, end) => ({
    id, season: 20262027, startTimeUTC: new Date(t0 + 1000).toISOString(), gameScheduleState: "OK",
    gameState: n >= end ? "FINAL" : n >= 2 ? "LIVE" : "PRE",
    awayTeam: { id: 1, abbrev: away, score: awayScore }, homeTeam: { id: 2, abbrev: home, score: homeScore },
    periodDescriptor: { number: 3, periodType: "REG" }, clock: { secondsRemaining: 900 - n, running: true }
  })
  let dropped = false
  return http.createServer((request, response) => {
    const n = Math.floor((Date.now() - t0) / 1000)
    const car = game(PIT_CAR, "PIT", "CAR", n, n >= 7 ? 1 : 0, n >= 4 ? 1 : 0, 12)
    const bos = game(NYI_BOS, "NYI", "BOS", n, 0, n >= 6 ? 1 : 0, 13)
    if (n === 9 && !dropped) {
      dropped = true
      return request.socket.destroy()
    }
    const reply = {
      "schedule/now": { gameWeek: [{ date: day, games: [car, bos] }] },
      ["score/" + day]: { games: [car, bos] },
      [`gamecenter/${PIT_CAR}/play-by-play`]: { ...car, plays: [] },
      [`gamecenter/${NYI_BOS}/play-by-play`]: { ...bos, plays: [] },
      "standings/now": { standings: [] }
    }[request.url.replace("/v1/", "")]
    response.writeHead(reply ? 200 : 404, { "Cache-Control": "max-age=1", ETag: `"${n}"` })
    response.end(reply && JSON.stringify(reply))
  })
}

test("an evening is recorded, and plays back as it was", async () => {
  const server = league(), dir = path.join(scratch, "recordings")
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve))
  const env = { ...process.env, NHL_API: `http://127.0.0.1:${server.address().port}/v1/`, TICK: 10 }
  const recorder = spawn("node", [path.join(__dirname, "../record.js"), dir, "CAR", "bos", "CAR"], { env })
  let output = ""
  recorder.stdout.on("data", chunk => { output += chunk })
  recorder.stderr.on("data", chunk => { output += chunk })
  await new Promise(resolve => recorder.on("exit", resolve))
  server.close()
  server.closeAllConnections()
  assert.match(output, /done: /)

  const files = fs.readdirSync(dir), file = path.join(dir, files[0])
  assert.equal(files.length, 1)
  assert.match(files[0], /PIT-CAR-NYI-BOS\.jsonl\.gz$/)
  const recording = load(file)
  assert.deepEqual(highlights(recording, 0, Infinity).map(({ what }) => what).sort(), [
    "2026020602 final 0-1", "2026020602 goal home 0-1",
    "2026020606 final 1-1", "2026020606 goal away 1-1", "2026020606 goal home 0-1"
  ])
  assert.ok(Object.values(recording.feeds).flat().some(look => look.error), "a failed look is kept too")

  const cut = path.join(scratch, "cut.gz")
  fs.writeFileSync(cut, fs.readFileSync(file).subarray(0, -40))
  assert.equal(load(cut).games.length, 2, "cut off mid-write, it's good up to there")

  assert.ok(await replay(file, { speed: 1, beat: 500, minutes: 0.26, quiet: true }))
})
