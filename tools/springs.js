// Gets the playoffs of every spring that isn't in data/springs.json yet from the
// league, and packs them into it. Once a year, when the Cup is won:
//   node tools/springs.js [<a year to get again>]...
// All of them take some ten minutes: the league only answers so many a minute.
const fs = require("node:fs"), path = require("node:path")
const { load, root } = require("../tests/load")
const Springs = load("data/Springs.js"), Teams = load("data/Teams.js"), Throwbacks = load("data/Throwbacks.js")

const API = "https://api-web.nhle.com/v1/", RECORDS = "https://records.nhl.com/site/api/"

// What the teams that are no more wore, and those of today before the '70s.
const OLD = {
  ARI: ["#8C2633", "#E2D6B5"], ATL: ["#041E42", "#5C88DA"], AFM: ["#C8102E", "#FFD100"], CAT: ["#111111", "#FFB81C"],
  CLR: ["#0033A0", "#FFD100"], DCG: ["#C8102E", "#FFFFFF"], DFL: ["#C8102E", "#FFB81C"], EDE: ["#0B2B5C", "#FFB81C"],
  HFD: ["#046A38", "#0072CE"], MMR: ["#6D1F2E", "#FFFFFF"], MNS: ["#009639", "#FFD100"], NYA: ["#00308F", "#C8102E"],
  OAK: ["#00573F", "#0072CE"], PHX: ["#8C2633", "#E2D6B5"], PIR: ["#111111", "#FFB81C"], QUE: ["#0072CE", "#C8102E"],
  SEN: ["#111111", "#C8102E"], SMT: ["#0B6B3A", "#C8102E"], TAN: ["#00205B", "#FFFFFF"], TSP: ["#00703C", "#FFFFFF"],
  VIC: ["#0B2B5C", "#FFB81C"], VMA: ["#6D1F2E", "#FFFFFF"], VMI: ["#6D1F2E", "#FFFFFF"], WIN: ["#00205B", "#C8102E"]
}

// The colors that go with a logo: its own, or those of the team's nearest one.
function colorsOf(abbrev, logo) {
  const old = Throwbacks.KITS.filter(({ file }) => file.slice(0, 3) === abbrev)
  const first = Number(/_(\d{4})/.exec(logo)?.[1] ?? 9999)
  const near = old.map(kit => [Math.abs(Number(kit.file.slice(4, 8)) - first), kit]).sort((a, b) => a[0] - b[0])[0]
  if (near && (near[0] < 8 || first < 1970)) return near[1]
  if (OLD[abbrev]) return { primary: OLD[abbrev][0], accent: OLD[abbrev][1] }
  return Teams.colors(abbrev)
}

// One request after the other, a little apart, and longer if the league says so.
let turn = Promise.resolve()
function ask(url, options) {
  const wait = ms => new Promise(resolve => setTimeout(resolve, ms))
  const answer = turn.then(async () => {
    for (let tries = 1; ; tries++) {
      await wait(50)
      const answer = await fetch(url, options).catch(() => null)
      if (answer && answer.status !== 429 && answer.status < 500) return answer
      if (tries === 6) throw new Error(`${url}: ${answer?.status ?? "no answer"}`)
      await wait(1000 * (Number(answer?.headers.get("retry-after")) || 2 ** tries))
    }
  })
  turn = answer.catch(() => {})
  return answer
}
async function get(url) {
  const answer = await ask(url)
  return answer.ok ? answer.text() : ""
}
async function exists(url) { return (await ask(url, { method: "HEAD", redirect: "manual" })).status === 200 }

async function spring(year, awards) {
  const season = `${year - 1}${year}`, bracket = await get(API + "playoff-bracket/" + year)
  const letters = (JSON.parse(bracket || "{}").series ?? []).map(({ seriesLetter }) => seriesLetter.toLowerCase())
  const read = extra => Springs.parse(year, colorsOf, bracket, schedules, extra)
  const [schedules, leaders] = await Promise.all([
    Promise.all(letters.map(letter => get(`${API}schedule/playoff-series/${season}/${letter}`))),
    get(`${API}skater-stats-leaders/${season}/3?categories=points&limit=1`)
  ])
  const now = read(), final = now && Springs.finalOf(now)
  // Not one that's still going on.
  if (!final?.games.length || (final.won < 0 && year > 1919)) return null
  const last = final.won < 0 ? "" : await get(`${API}gamecenter/${final.games.at(-1).id}/landing`)
  const found = read({ awards, leaders, last })
  for (const person of [found.mvp, found.scorer]) {
    if (person?.photo && !await exists(person.photo)) person.photo = ""
  }
  return found
}

async function main() {
  const file = path.join(root, "data/springs.json"), again = process.argv.slice(2).map(Number)
  const old = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, "utf8")) : { springs: [] }
  const springs = Springs.years(old).filter(year => !again.includes(year)).map(year => Springs.unpack(old, year))
  const awards = await get(RECORDS + "award-details?cayenneExp=trophyId=7")
  for (let year = Springs.FIRST; year <= new Date().getFullYear(); year++) {
    const found = springs.some(known => known.year === year) ? null : await spring(year, awards)
    if (found) springs.push(found)
  }
  springs.sort((a, b) => a.year - b.year)
  fs.writeFileSync(file, JSON.stringify(Springs.pack(springs)) + "\n")
  console.log(`${springs.length} springs`)
}
main()
