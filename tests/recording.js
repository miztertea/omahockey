// What record.js saved: reading it back, and serving it again.
const fs = require("node:fs"), http = require("node:http"), os = require("node:os"), path = require("node:path")
const zlib = require("node:zlib")

const logos = path.join(os.homedir(), ".cache/omarchy/miztertea.omahockey/logos")

const maxAge = look => {
  const found = /max-age=(\d+)/.exec((look.h && look.h["cache-control"]) || "")
  return found ? Number(found[1]) : -1
}
const age = look => Number(look.h && look.h.age) || 0

// { games, feeds, start, end }: feeds has every look at each path, in order,
// with at, when it arrived. One that was cut off mid-write is good up to there.
function load(file) {
  const text = zlib.gunzipSync(fs.readFileSync(file), { finishFlush: zlib.constants.Z_SYNC_FLUSH }).toString()
  const lines = []
  for (const line of text.split("\n")) {
    try { lines.push(JSON.parse(line)) } catch { break }
  }
  const [head, ...looks] = lines
  const feeds = {}
  for (const look of looks) {
    const feed = feeds[look.path] ||= []
    // The body was only written down when it had changed.
    if (look.status === 200 && look.body === undefined) {
      const same = feed.findLast(earlier => earlier.status === 200)
      if (!same) continue
      look.body = same.body
    }
    look.at = look.t + (look.ms || 0)
    feed.push(look)
  }
  return { games: head.games, feeds, start: looks[0].t, end: looks.at(-1).t }
}

// The league as it was, from a time in the recording, faster or not. Copies
// come out when they were first seen, and age from there. At the speed it was,
// their stamps are right as well: see Reply.js.
async function serve(recording, { from, speed }) {
  // The same moment of a second as it was, for the stamps to be on one.
  const zero = Date.now() - ((Date.now() - from) % 1000 + 1000) % 1000
  const now = () => from + (Date.now() - zero) * speed

  function answer(request, response) {
    const logo = /^\/logo\/([A-Z]{3})_dark\.svg$/.exec(request.url)
    if (logo) {
      return fs.readFile(path.join(logos, logo[1] + ".svg"), (error, svg) => {
        response.statusCode = error ? 404 : 200
        response.end(svg)
      })
    }
    const looks = recording.feeds[request.url.replace("/v1/", "")] || [], t = now()
    // Something asked for before it was first saved gets that first copy.
    const look = looks.findLast(earlier => earlier.at <= t) || looks[0]
    // The other weeks weren't saved, and the schedule waits for them.
    if (!look && request.url.startsWith("/v1/schedule/")) return response.end('{"gameWeek":[]}')
    if (!look) return response.writeHead(404).end()
    if (look.error) return request.socket.destroy()

    const headers = {}, aged = Math.floor((age(look) + Math.max(0, t - look.at) / 1000) / speed)
    if (look.h.etag) headers.etag = speed !== 1 ? look.h.etag : look.h.etag.replace(/^W\/"([0-9a-f]{8})\b/,
      (all, stamp) => `W/"${(parseInt(stamp, 16) + (zero - from) / 1000).toString(16)}`)
    if (maxAge(look) >= 0) headers["cache-control"] = "max-age=" + Math.round(maxAge(look) / speed)
    if (aged) headers.age = aged
    // Start times move along, for what goes by the time of day.
    const moved = iso => new Date(zero + (Date.parse(iso) - from) / speed).toISOString()
    response.writeHead(look.status, headers)
    response.end((look.body || "").replace(/("startTimeUTC":\s*")([^"]+)/g, (all, key, iso) => key + moved(iso)))
  }

  const server = http.createServer(answer)
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve))
  return {
    base: "http://127.0.0.1:" + server.address().port,
    now,
    stop() { server.close(); server.closeAllConnections() }
  }
}

// What there was to see between two times: each time a score went up, and each
// final, as { at, what }.
function highlights({ games, feeds }, from, to) {
  const found = []
  for (const { id } of games) {
    let previous = null
    for (const look of feeds[`gamecenter/${id}/play-by-play`] || []) {
      if (look.status !== 200 || look.at > to) continue
      const { gameState, awayTeam, homeTeam, periodDescriptor = {} } = JSON.parse(look.body)
      const now = { away: awayTeam.score || 0, home: homeTeam.score || 0, over: /^(OFF|FINAL)$/.test(gameState) }
      const score = `${now.away}-${now.home}`
      if (previous && look.at > from) {
        for (const side of ["away", "home"]) {
          if (now[side] > previous[side] && periodDescriptor.periodType !== "SO") {
            found.push({ at: look.at, what: `${id} goal ${side} ${score}` })
          }
        }
        if (now.over && !previous.over) found.push({ at: look.at, what: `${id} final ${score}` })
      }
      previous = now
    }
  }
  return found
}

// How the league published each feed, a line for each.
function stats({ feeds }) {
  const sorted = list => list.toSorted((a, b) => a - b)
  const middle = list => list.length ? sorted(list)[list.length >> 1] : "-"
  return Object.entries(feeds).map(([feed, looks]) => {
    const good = looks.filter(look => look.status === 200)
    const isNew = (look, i) => i === 0 || look.h.etag !== good[i - 1].h.etag
    const copies = good.filter(isNew)
    const apart = sorted(copies.slice(1).map((look, i) => Math.round((look.at - copies[i].at) / 1000)))
    // Against when the copy before it was to run out.
    const late = good.flatMap((look, i) => i && isNew(look, i)
      ? [look.t - (good[i - 1].at + 1000 * Math.max(0, maxAge(good[i - 1]) - age(good[i - 1])))] : [])
    const different = new Set(good.map(look => look.body)).size
    return `${feed}: ${looks.length} looks, ${looks.length - good.length} failed, `
      + `${copies.length} copies, ${different} different; ${middle(apart)} s apart `
      + `(${apart[0] ?? "-"} to ${apart.at(-1) ?? "-"}), seen ${middle(late)} ms after it was due`
  })
}

module.exports = { load, serve, highlights, stats }
