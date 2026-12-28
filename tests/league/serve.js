// node tests/league/serve.js <folder> [minute]
//
// The made-up league, for pictures. In the folder it makes a copy of the plugin
// that asks this instead of the NHL, and then answers it: with the evening recorded
// in recordings/, from that minute on or from the same time of day, and whatever
// else it asks for as the league has it now. All of it renamed on the way, see
// rename.js. What the league sent is kept in recordings/, to ask once.
//
// Also in recordings/: goal.mp4, which is every video, and faces/, with a photo
// of a player as varko.png, say. Who has none there gets a drawing.
const { execFileSync } = require("node:child_process")
const fs = require("node:fs"), http = require("node:http"), path = require("node:path")
const { TEAMS, find, standIn } = require("./teams")
const { learn, rename, original, marks, prose, renameSprings } = require("./rename")
const { hash, last, plain } = require("./names")
const { logo, portrait } = require("./art")
const { cup } = require("./cup")
const { load, serve } = require("../recording")

const PORT = 8123, HERE = `http://127.0.0.1:${PORT}`
const ROOT = path.join(__dirname, "../.."), SAVED = path.join(ROOT, "recordings")
const GAME = 2026020606
const HOSTS = {
  "/web/": "https://api-web.nhle.com/", "/stats/": "https://api.nhle.com/",
  "/records/": "https://records.nhl.com/", "/forge/": "https://forge-dapi.d3.nhle.com/"
}
const CROWD = "anoisesrc=color=pink:amplitude=0.35,tremolo=f=0.9:d=0.8,tremolo=f=3.1:d=0.6"
const PICTURES = { "/assets/": "https://assets.nhle.com/", "/media/": "https://media.d3.nhle.com/" }

// ---- The plugin, asking here -------------------------------------------------

function copyPlugin(folder) {
  const home = path.join(folder, "plugin")
  fs.rmSync(home, { recursive: true, force: true })
  for (const name of ["manifest.json", ...fs.readdirSync(ROOT).filter(name => name.endsWith(".qml")),
    "data", "i18n", "lib", "menu", "scorebug", "tests/render", "tests/render.sh"]) {
    fs.cpSync(path.join(ROOT, name), path.join(home, name), { recursive: true })
  }
  const edit = (name, change) => {
    const file = path.join(home, name), before = fs.readFileSync(file, "utf8"), after = change(before)
    if (after === before) throw new Error("nothing to change in " + name)
    fs.writeFileSync(file, after)
  }
  // The addresses, plain and in patterns.
  const sources = fs.readdirSync(home, { recursive: true }).filter(name => /\.(js|qml)$/.test(name))
  for (const name of sources) {
    const file = path.join(home, name)
    const moved = Object.entries({ ...HOSTS, ...PICTURES }).reduce((text, [ours, theirs]) => {
      const pattern = theirs.replace(/[/.]/g, "\\$&")
      return text.replaceAll(theirs, HERE + ours).replaceAll(pattern, (HERE + ours).replace(/[/.]/g, "\\$&"))
    }, fs.readFileSync(file, "utf8"))
    fs.writeFileSync(file, moved)
  }
  edit("data/Feed.qml", text => text.replace('"=https"', '"=http"'))
  edit("data/Teams.js", text => text.replace(/const TEAMS = \[[^]*?\n\]\.map/, "const TEAMS = " + JSON.stringify(
    TEAMS.map(({ abbrev, id, name, division, primary, accent }) => [abbrev, id, name, division, primary, accent])
  ) + ".map"))
  edit("data/Throwbacks.js", text => text.replace(/const KITS = \[[^]*?\n\]/, "const KITS = []"))
  edit("data/springs.json", text => JSON.stringify(renameSprings(JSON.parse(text))))
  edit("i18n/en.json", marks)
  // Made-up games have real players in them too.
  const sheets = fs.readdirSync(path.join(home, "tests/render")).map(name => "tests/render/" + name)
  for (const name of ["lib/Demo.js", ...sheets]) {
    const file = path.join(home, name)
    fs.writeFileSync(file, prose(fs.readFileSync(file, "utf8")))
  }
  const cached = /"file:\/\/" \+ Quickshell.env\("HOME"\) \+ "[^"]*" \+ file \+ ".svg"/
  edit("tests/render/Sheet.qml", text => text.replace(cached, `"${HERE}/assets/logos/nhl/svg/" + file + "_dark.svg"`))
  edit("scorebug/panel/Player.qml", text => text
    .replace('["env", "yt-dlp"', '["sh", "-c", "echo https://goal", "yt-dlp"')
    .replace("media.source = source", `media.source = "file://${SAVED}/goal.mp4"`))
  // A crowd that's only seen on the meter.
  edit("Radio.qml", text => text.replace(/"-rw_timeout".*modelData/, `"-re", "-f", "lavfi", "-i", "${CROWD}"`)
    .replace(/"-f", "pulse".*"default"/, '"-f", "null", "-"'))
}

// The pictures' addresses in an answer.
const here = text => Object.entries(PICTURES).reduce((all, [ours, theirs]) => all.replaceAll(theirs, HERE + ours), text)

// ---- What it asks for --------------------------------------------------------

const wait = ms => new Promise(done => setTimeout(done, ms))
let queue = Promise.resolve()
// From the league, one at a time, or as it was the last time.
function ask(address) {
  const file = path.join(SAVED, "league", hash(address) + ".json")
  if (fs.existsSync(file)) return fs.readFileSync(file, "utf8")
  queue = queue.catch(() => {}).then(async () => {
    for (let tries = 0; tries < 5; tries++) {
      const reply = await fetch(address), body = await reply.text()
      if (reply.ok) {
        JSON.parse(body)
        fs.mkdirSync(path.dirname(file), { recursive: true })
        fs.writeFileSync(file, body)
        await wait(1000)
        return body
      }
      if (reply.status !== 429) break
      await wait(1000 * (Number(reply.headers.get("retry-after")) || 15))
    }
    throw new Error("no answer from " + address)
  })
  return queue
}

const called = new Map()
async function meetEverybody() {
  const people = []
  for (const { real } of TEAMS) {
    const roster = JSON.parse(await ask(`${HOSTS["/web/"]}v1/roster/${real}/current`))
    Object.values(roster).flat().forEach(({ id, firstName, lastName }) =>
      people.push({ id: String(id), first: firstName.default, last: lastName.default }))
  }
  const { standings } = JSON.parse(await ask(HOSTS["/web/"] + "v1/standings/now"))
  learn(people, standings)
  people.forEach(person => called.set(person.id, plain(last(person.last))))
}

const stills = new Map()
function still(second) {
  if (!stills.has(second)) {
    stills.set(second, execFileSync("ffmpeg", ["-v", "error", "-ss", second, "-i", path.join(SAVED, "goal.mp4"),
      "-frames:v", 1, "-q:v", 2, "-f", "mjpeg", "-"]))
  }
  return stills.get(second)
}

const teamIn = address => find(/[/_]([A-Z]{3})(?=[/_])/.exec(address)?.[1])
function picture(address) {
  if (address.endsWith(".svg")) {
    const abbrev = /\/([A-Z]{2,4})[^/]*\.svg$/.exec(address)?.[1]
    return ["image/svg+xml", logo(find(abbrev) ?? { ...standIn("OLD"), abbrev })]
  }
  if (address.includes("sc-banner")) return ["image/png", cup()]
  const player = /\/(\d+)\.png$/.exec(address)?.[1]
  if (player) {
    const photo = path.join(SAVED, "faces", (called.get(player) ?? player) + ".png")
    if (fs.existsSync(photo)) return ["image/png", fs.readFileSync(photo)]
    return ["image/png", portrait(player, teamIn(address) ?? find("OMA"))]
  }
  return ["image/jpeg", still(hash(address) % 53 / 10)]
}

async function start(folder, minute) {
  await meetEverybody()
  copyPlugin(folder)
  const recording = load(path.join(SAVED, fs.readdirSync(SAVED).find(name => name.endsWith(".gz"))))
  const DAY = 24 * 3600000, sameTime = Date.now() - Math.floor((Date.now() - recording.start) / DAY) * DAY
  const from = minute ? recording.start + minute * 60000 : sameTime
  const evening = await serve(recording, { from, speed: 1 })

  http.createServer(async (request, response) => {
    try {
      const { url } = request
      if (Object.keys(PICTURES).some(start => url.startsWith(start))) {
        const [type, body] = picture(url)
        response.setHeader("content-type", type)
        return response.end(body)
      }
      const host = Object.keys(HOSTS).find(start => url.startsWith(start)), at = original(url)
      if (!host) return response.writeHead(404).end()
      if (recording.feeds[at.replace("/web/v1/", "")]) {
        const reply = await fetch(evening.base + at.replace("/web/", "/"))
        for (const name of ["etag", "cache-control", "age"]) {
          if (reply.headers.has(name)) response.setHeader(name, reply.headers.get(name))
        }
        response.statusCode = reply.status
        return response.end(reply.ok ? here(rename(await reply.text(), at, GAME)) : "")
      }
      response.end(here(rename(await ask(HOSTS[host] + at.slice(host.length)), at, GAME)))
    } catch (error) {
      console.error(request.url, error.message)
      response.writeHead(502).end()
    }
  }).listen(PORT, "127.0.0.1", () => console.log("ready"))
}

const [folder, minute] = process.argv.slice(2)
start(path.resolve(folder), Number(minute))
