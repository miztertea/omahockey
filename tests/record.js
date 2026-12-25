// node tests/record.js <folder> <team or game id>...
// Saves everything the NHL sends about the next game of each team, from 20
// minutes before the first starts to 10 minutes after the last is over, for
// replay.js. One line of JSON for each reply, gzipped: when we asked, how long
// it took, the headers that say when the next copy is due, and what it said,
// if that's changed. Every line is whole on its own, so it can be stopped, or
// die, at any time.
const fs = require("fs"), path = require("path"), zlib = require("zlib")
const API = process.env.NHL_API || "https://api-web.nhle.com/v1/"
const TICK = Number(process.env.TICK) || 1000   // ms; the tests hurry it
const KEEP = ["date", "age", "cache-control", "etag", "last-modified", "cf-cache-status", "content-encoding"]
const sleep = ms => new Promise(r => setTimeout(r, ms))
const [dir, ...want] = process.argv.slice(2)
if (!want.length) { console.error("usage: node tests/record.js <folder> <team or game id>..."); process.exit(2) }

let file = "", looks = 0, copies = 0, failed = 0
const last = {}
async function look(feed) {
  const t = Date.now(), line = { t, path: feed }
  let body = ""
  try {
    const r = await fetch(API + feed, { signal: AbortSignal.timeout(9000) })
    body = await r.text()
    line.ms = Date.now() - t; line.status = r.status; line.h = {}
    if (r.url !== API + feed) line.url = r.url
    KEEP.forEach(k => { if (r.headers.get(k) !== null) line.h[k] = r.headers.get(k) })
    if (body !== last[feed]) { line.body = body; if (r.ok) { last[feed] = body; copies++ } }
    if (!r.ok) failed++
  } catch (e) { line.ms = Date.now() - t; line.error = String(e.cause && e.cause.code || e.name); failed++ }
  looks++
  if (file) fs.appendFileSync(file, zlib.gzipSync(JSON.stringify(line) + "\n"))
  let json = null
  if (line.status === 200) try { json = JSON.parse(body) } catch (e) {}
  return { line, json }
}

let done = false
// Live feeds: every 5 seconds, and every second once a new copy is due, to
// catch when it really comes. The plugin's own timing isn't used, as that's
// what these recordings are to check.
async function follow(feed, heard) {
  while (!done) {
    const t = Date.now(), { line, json } = await look(feed)
    if (json && heard) heard(json)
    const most = /max-age=(\d+)/.exec(line.h && line.h["cache-control"] || "")
    const left = most ? Number(most[1]) - (Number(line.h.age) || 0) : 5
    await sleep(Math.max(0, t + TICK * Math.max(1, Math.min(5, left + 0.3)) - Date.now()))
  }
}
async function every(ticks, feed) { while (!done) { await look(feed()); for (let i = 0; i < ticks && !done; i++) await sleep(TICK) } }

async function main() {
  let games = []
  while (!games.length) {
    const { json } = await look("schedule/now")
    if (json) {
      const all = json.gameWeek.flatMap(d => d.games.map(g => Object.assign({ day: d.date }, g)))
      games = want.map(w => all.find(g => String(g.id) === w || !/^(OFF|FINAL)$/.test(g.gameState) && [g.awayTeam.abbrev, g.homeTeam.abbrev].includes(w.toUpperCase())))
      if (games.includes(undefined)) { console.error("no game this week for " + want[games.indexOf(undefined)]); process.exit(1) }
      games = [...new Map(games.map(g => [g.id, g])).values()]
    } else await sleep(TICK * 30)
  }
  const name = g => `${g.awayTeam.abbrev}@${g.homeTeam.abbrev}`, starts = games.map(g => Date.parse(g.startTimeUTC))
  const from = Math.min(...starts) - 20 * 60 * TICK, limit = Math.max(...starts) + 7 * 3600 * TICK
  if (from > Date.now()) console.log("waiting until " + new Date(from).toLocaleString() + " for " + games.map(name).join(", "))
  while (Date.now() < from) await sleep(Math.min(30000, from - Date.now()))

  fs.mkdirSync(dir, { recursive: true })
  const stamp = new Date().toISOString().slice(0, 19).replace(/:/g, "")
  file = path.join(dir, `${stamp}-${games.map(name).join("-").replace(/@/g, "-")}.jsonl.gz`)
  fs.appendFileSync(file, zlib.gzipSync(JSON.stringify({ v: 1, t: Date.now(), games: games.map(g => ({ id: g.id, day: g.day, start: g.startTimeUTC, away: g.awayTeam.abbrev, home: g.homeTeam.abbrev })) }) + "\n"))
  Object.keys(last).forEach(k => delete last[k])
  console.log("recording to " + file)

  const state = {}
  games.forEach(g => follow(`gamecenter/${g.id}/play-by-play`, j => {
    const now = [j.gameState, j.awayTeam.score, j.homeTeam.score].join(" ")
    if (now !== state[g.id]) console.log(new Date().toLocaleTimeString(), name(g), now)
    state[g.id] = now
  }))
  ;[...new Set(games.map(g => g.day))].forEach(d => follow("score/" + d))
  every(300, () => "schedule/now"); every(600, () => "standings/now")
  every(1800, () => "playoff-bracket/" + String(games[0].season).slice(4))

  let over = 0
  while (Date.now() < limit) {
    await sleep(TICK)
    if (!games.every(g => /^(OFF|FINAL)/.test(state[g.id] || ""))) over = 0
    else if (!over) over = Date.now()
    else if (Date.now() - over > 600 * TICK) break
  }
  done = true
  await sleep(TICK)
  console.log(`done: ${looks} looks, ${copies} different copies, ${failed} failed, ${(fs.statSync(file).size / 1e6).toFixed(1)} MB`)
  process.exit()
}
main().catch(e => { console.error(e); process.exit(1) })
