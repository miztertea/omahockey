// node tests/record.js <folder> <team or game id>...
//
// Saves everything the NHL sends about the next game of each team, from 20
// minutes before the first starts to 10 minutes after the last is over, for
// replay.js.
//
// The file is gzipped, a line of JSON for each reply: when we asked, how long
// it took, the headers that say when the next copy is due, and what it said, if
// that has changed. Every line is whole on its own, so it can be stopped, or
// die, at any time.
const fs = require("node:fs"), path = require("node:path"), zlib = require("node:zlib")

const API = process.env.NHL_API || "https://api-web.nhle.com/v1/"
const TICK = Number(process.env.TICK) || 1000   // a second, unless a test is in a hurry
const MINUTE = 60 * TICK
const HEADERS = ["date", "age", "cache-control", "etag", "last-modified", "cf-cache-status", "content-encoding"]

const [dir, ...wanted] = process.argv.slice(2)
if (!wanted.length) {
  console.error("usage: node tests/record.js <folder> <team or game id>...")
  process.exit(2)
}

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms))
const isOver = state => /^(OFF|FINAL)$/.test(state)
const nameOf = game => `${game.awayTeam.abbrev}@${game.homeTeam.abbrev}`

let file = ""             // nothing is written down before there is one
let done = false
const latest = {}         // the last good body from each feed
const count = { looks: 0, copies: 0, failed: 0 }

function write(line) { if (file) fs.appendFileSync(file, zlib.gzipSync(JSON.stringify(line) + "\n")) }

// One request, written down. Gives the line, and the reply if it was a good one.
async function look(feed) {
  const t = Date.now(), line = { t, path: feed }
  let json = null
  count.looks++
  try {
    const response = await fetch(API + feed, { signal: AbortSignal.timeout(9000) })
    const body = await response.text()
    line.ms = Date.now() - t
    line.status = response.status
    line.h = Object.fromEntries(HEADERS.filter(name => response.headers.has(name))
      .map(name => [name, response.headers.get(name)]))
    if (response.url !== API + feed) line.url = response.url
    if (body !== latest[feed]) line.body = body
    if (response.ok) {
      if (body !== latest[feed]) count.copies++
      latest[feed] = body
      json = JSON.parse(body)
    } else {
      count.failed++
    }
  } catch (error) {
    line.ms ??= Date.now() - t
    line.error = String(error.cause?.code || error.name)
    count.failed++
  }
  write(line)
  return { line, json }
}

// A live feed: every 5 seconds, and every second once a new copy is due, to
// catch when it really comes. Not the plugin's own timing, as that's what these
// recordings are to check.
async function follow(feed, onReply = () => {}) {
  while (!done) {
    const t = Date.now(), { line, json } = await look(feed)
    if (json) onReply(json)
    const maxAge = /max-age=(\d+)/.exec(line.h?.["cache-control"])
    const left = maxAge ? Number(maxAge[1]) - (Number(line.h.age) || 0) : 5
    const wait = TICK * Math.max(1, Math.min(5, left + 0.3))
    await sleep(Math.max(0, t + wait - Date.now()))
  }
}

async function repeat(minutes, feed) {
  while (!done) {
    await look(feed)
    await sleep(minutes * MINUTE)
  }
}

// The game asked for by its id, or a team's next one.
function find(schedule, wish) {
  const games = schedule.gameWeek.flatMap(({ date, games }) => games.map(game => ({ day: date, ...game })))
  return games.find(game => String(game.id) === wish || (!isOver(game.gameState)
    && [game.awayTeam.abbrev, game.homeTeam.abbrev].includes(wish.toUpperCase())))
}

async function chooseGames() {
  for (;;) {
    const { json } = await look("schedule/now")
    if (json) {
      const found = wanted.map(wish => find(json, wish)), missing = found.indexOf(undefined)
      if (missing >= 0) throw new Error("no game this week for " + wanted[missing])
      return [...new Map(found.map(game => [game.id, game])).values()]
    }
    await sleep(MINUTE / 2)
  }
}

async function main() {
  const games = await chooseGames(), starts = games.map(game => Date.parse(game.startTimeUTC))
  const begin = Math.min(...starts) - 20 * MINUTE, limit = Math.max(...starts) + 7 * 60 * MINUTE
  if (begin > Date.now()) {
    console.log(`waiting until ${new Date(begin).toLocaleString()} for ${games.map(nameOf).join(", ")}`)
  }
  // In short naps, as the computer may be asleep for part of it.
  while (Date.now() < begin) await sleep(Math.min(30000, begin - Date.now()))

  fs.mkdirSync(dir, { recursive: true })
  const stamp = new Date().toISOString().slice(0, 19).replaceAll(":", "")
  file = path.join(dir, `${stamp}-${games.map(nameOf).join("-").replaceAll("@", "-")}.jsonl.gz`)
  write({
    v: 1, t: Date.now(),
    games: games.map(({ id, day, startTimeUTC, awayTeam, homeTeam }) =>
      ({ id, day, start: startTimeUTC, away: awayTeam.abbrev, home: homeTeam.abbrev }))
  })
  // Everything from here on is in the file in full at least once.
  Object.keys(latest).forEach(feed => delete latest[feed])
  console.log("recording to " + file)

  const states = {}
  for (const game of games) {
    follow(`gamecenter/${game.id}/play-by-play`, ({ gameState, awayTeam, homeTeam }) => {
      const state = [gameState, awayTeam.score, homeTeam.score].join(" ")
      if (state !== states[game.id]) console.log(new Date().toLocaleTimeString(), nameOf(game), state)
      states[game.id] = state
    })
  }
  new Set(games.map(game => game.day)).forEach(day => follow("score/" + day))
  repeat(5, "schedule/now")
  repeat(10, "standings/now")
  repeat(30, "playoff-bracket/" + String(games[0].season).slice(4))

  let overSince = 0
  while (Date.now() < limit && !(overSince && Date.now() - overSince > 10 * MINUTE)) {
    await sleep(TICK)
    const allOver = games.every(game => isOver((states[game.id] || "").split(" ")[0]))
    overSince = allOver ? overSince || Date.now() : 0
  }
  done = true
  await sleep(TICK)
  const { looks, copies, failed } = count, size = (fs.statSync(file).size / 1e6).toFixed(1)
  console.log(`done: ${looks} looks, ${copies} different copies, ${failed} failed, ${size} MB`)
}

main().then(() => process.exit(0), error => {
  console.error(error.message)
  process.exit(1)
})
