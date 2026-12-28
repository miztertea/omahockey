const test = require("node:test"), assert = require("node:assert/strict")
const { load, catalog } = require("../load")
const Usage = load("data/Usage.js")

const HOUR = 3600000, api = "https://api-web.nhle.com/v1/"

test("what each address is for", () => {
  const kinds = {
    live: [api + "score/2026-12-28", api + "gamecenter/2026020612/play-by-play"],
    stats: [api + "gamecenter/2026020612/landing", api + "gamecenter/2026020612/right-rail"],
    videos: ["https://forge-dapi.d3.nhle.com/v2/content/en-us/videos?$limit=50&tags.slug=gameid-2026020612"],
    schedule: [api + "schedule/now"],
    standings: [api + "standings/now", api + "playoff-bracket/2026"],
    pages: [api + "player/8478427/landing", api + "roster/CAR/current",
      "https://api.nhle.com/stats/rest/en/milestones/skaters", "https://records.nhl.com/site/api/franchise-detail?x=1"],
    pictures: ["https://assets.nhle.com/logos/nhl/svg/CAR_dark.svg", "https://assets.nhle.com/mugs/nhl/1/CAR/2.png",
      "https://media.d3.nhle.com/image/private/t_ratio16_9-size20/prd/abc"]
  }
  assert.deepEqual(Object.keys(kinds), Usage.KINDS)
  for (const [kind, addresses] of Object.entries(kinds)) {
    assert.ok(catalog["network." + kind], kind)
    for (const address of addresses) assert.equal(Usage.kindOf(address), kind, address)
  }
})

test("how much came, by the hour and the day", () => {
  const now = 1000 * HOUR, live = bytes => `bytes ${bytes} ${api}score/now\n`
  let log = Usage.add([], live(5), now - 25 * HOUR)
  log = Usage.add(log, live(10), now - 2 * HOUR)
  log = Usage.add(log, `curl: (22) error: 404\n${live(100)}${live(0)}bytes 7 ${api}standings/now\n`, now)
  log = Usage.add(log, live(1), now + 1000)
  assert.equal(log.length, 3, "one for each kind in five minutes, and none over a day old")
  const hour = Usage.sum(log, now - HOUR), day = Usage.sum(log, now - 24 * HOUR)
  assert.deepEqual([hour.requests, hour.bytes, hour.kinds.live, hour.kinds.standings], [4, 108, 101, 7])
  assert.deepEqual([day.requests, day.bytes, day.kinds.videos], [5, 118, 0])
})

test("it's still there after a restart, if it makes sense", () => {
  const now = 1000 * HOUR, log = Usage.add([], `bytes 5 ${api}score/now\n`, now)
  assert.deepEqual(Usage.read(Usage.write(log), now), log)
  assert.deepEqual(Usage.read(Usage.write(log), now + 25 * HOUR), [], "too old")
  for (const junk of ["", "null", "[]", '{"log":5}', '{"log":[null,{"kind":"<b>","at":1}]}']) {
    assert.deepEqual(Usage.read(junk, now), [], junk)
  }
  const [odd] = Usage.read(JSON.stringify({ log: [{ at: now, kind: "live", requests: "<b>", bytes: -5 }] }), now)
  assert.deepEqual([odd.requests, odd.bytes], [0, 0])
})
