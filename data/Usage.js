.pragma library
.import "Clean.js" as Clean

// What the league was asked for, and how much came. Kept by the five minutes, for
// a day, as [{ at, kind, requests, bytes }, ...].

const SLOT = 5 * 60000, DAY = 24 * 3600000
const KINDS = ["live", "stats", "videos", "schedule", "standings", "pages", "pictures"]

function kindOf(address) {
  const page = address.split("?")[0]
  if (/\.(png|svg|jpe?g)$|\/image\//.test(page)) return "pictures"
  if (/\/(score\/|gamecenter\/\d+\/play-by-play)/.test(page)) return "live"
  if (page.includes("/gamecenter/")) return "stats"
  if (page.endsWith("/videos")) return "videos"
  if (page.includes("/schedule/")) return "schedule"
  if (/\/(standings|playoff-bracket)\//.test(page)) return "standings"
  return "pages"
}

// With what curl said of some more: "bytes 1234 https://..." for each.
function add(log, said, now) {
  const at = Math.floor(now / SLOT) * SLOT
  const kept = log.filter(entry => entry.at > now - DAY).map(entry => Object.assign({}, entry))
  said.split("\n").forEach(line => {
    const [, bytes, address] = /^bytes (\d+) (\S+)$/.exec(line) ?? []
    if (!address) return
    const kind = kindOf(address)
    let entry = kept.find(other => other.at === at && other.kind === kind)
    if (!entry) kept.push(entry = { at, kind, requests: 0, bytes: 0 })
    entry.requests++
    entry.bytes += Number(bytes)
  })
  return kept
}

// As it was saved, which is checked like anything from outside.
const MOST = 1000000000
function read(text, now) {
  return Clean.list(Clean.parseJson(text)?.log, KINDS.length * (DAY / SLOT + 1))
    .filter(entry => KINDS.includes(entry?.kind) && entry.at > now - DAY && entry.at <= now)
    .map(({ at, kind, requests, bytes }) =>
      ({ at, kind, requests: Clean.integer(requests, MOST), bytes: Clean.integer(bytes, MOST) }))
}
function write(log) { return JSON.stringify({ log }) }

// Since then, all of it and by kind: { requests, bytes, kinds: { live: bytes } }.
function sum(log, since) {
  const total = { requests: 0, bytes: 0, kinds: {} }
  KINDS.forEach(kind => { total.kinds[kind] = 0 })
  log.filter(({ at }) => at > since).forEach(({ kind, requests, bytes }) => {
    total.requests += requests
    total.bytes += bytes
    total.kinds[kind] += bytes
  })
  return total
}
