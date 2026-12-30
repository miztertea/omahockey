// The real Feed.qml in a Quickshell of its own, against a pretend NHL.
const { describe, test } = require("node:test"), assert = require("node:assert/strict")
const { execFileSync } = require("node:child_process"), fs = require("node:fs"), path = require("node:path")
const http = require("node:http")
const { run, feedOptions, scratch, atOnce } = require("../quickshell")
const { IDS, day, car, game, listen, openLeague } = require("./league")

// Everything a Feed said in that time, by name.
async function watch(base, ms, options) {
  const said = {}
  const shell = run(`
  function look(name) {
    say(name, { current: feed.currentId, active: feed.activeGames.map(g => g.id), next: feed.nextGames.map(g => g.id),
      over: feed.games.filter(g => g.state === "FINAL").map(g => g.id), records: feed.records, playoffs: feed.playoffs,
      logo: feed.kit("CAR").logo, badLogo: feed.kit("BOS").logo })
  }
  Feed {
    id: feed
    ${feedOptions(base, { beat: 400, settings: { teams: ["CAR", "BOS"] }, ...options })}
    onGoal: (game, sides) => root.say("goal", [game.id, ...sides])
    onFinished: game => root.say("finished", feed.horns[game.id] ? game.id : "no horn")
    onCurrentIdChanged: root.say("current", currentId)
    onUpdated: {
      const reading = readings["${IDS.car}"]
      if (reading) root.say("copy", { score: reading.home.score, at: Date.now(), age: Date.now() - reading.taken })
    }
  }
  // Later, as which of them completes first is anyone's guess.
  Component.onCompleted: Qt.callLater(() => look("start"))
  Timer { interval: ${ms}; running: true; onTriggered: { root.look("end"); Qt.quit() } }`,
  { onSaid: (name, value) => (said[name] ||= []).push(value) })
  assert.deepEqual(await shell.exited, [])
  return { goal: [], copy: [], ...said, start: said.start[0], end: said.end[0] }
}

describe("the feed", { concurrency: atOnce, timeout: 120000 }, () => {
  test("follows an evening, and has it at once the next time, offline", async () => {
    const league = await openLeague(), cache = "cache dir"
    const playoffs = {
      year: 2027, clinched: ["CAR"], over: false,
      series: { C: [{ abbrev: "CAR", seed: "M1", wins: 0 }, { abbrev: "BUF", seed: "WC2", wins: 0 }] }
    }
    const { current, goal, finished, end } = await watch(league.base, 9000, { cache })
    assert.deepEqual(current.filter(Boolean), [IDS.car, IDS.bos], "the top team, then the next one on")
    assert.deepEqual(goal.sort(), [[IDS.car, "home"], [IDS.bos, "away"]], "each goal once")
    assert.deepEqual(finished, [IDS.car])
    assert.deepEqual([end.active, end.next, end.over], [[IDS.bos], [IDS.next], [IDS.over, IDS.car]])
    assert.deepEqual([end.records, end.playoffs], [{ CAR: "22-4-3" }, playoffs])
    assert.match(end.logo, /^file:.*cache%20dir/)
    assert.equal(end.badLogo, "", "a page that isn't a logo is not kept")
    assert.ok(!league.looks[`gamecenter/${IDS.dal}/play-by-play`], "nobody follows that one")
    league.stop()

    const again = await watch(league.base, 1500, { cache })
    assert.deepEqual([again.start.next, again.start.records, again.start.playoffs],
      [[IDS.next], { CAR: "22-4-3" }, playoffs], "before any request")
    assert.deepEqual([again.goal, again.end.next], [[], [IDS.next]])
    assert.match(again.end.logo, /^file:/)
  })

  test("has last week's results, and everybody's scores while somebody looks", async () => {
    const league = await openLeague(), said = {}
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { beat: 400, settings: { teams: ["CAR"] }, cache: "around" })}
      onGoal: game => root.say("goal", game.id)
    }
    function look(name) {
      const around = feed.leagueGames.map(g => [g.id, g.state, g.awayScore])
      say(name, [feed.results.map(g => g.id), around, Object.keys(feed.others).length])
    }
    Timer { interval: 2500; running: true; onTriggered: { root.look("before"); feed.browsing = true } }
    Timer { interval: 6000; running: true; onTriggered: { root.look("after"); Qt.quit() } }`,
    { onSaid: (name, value) => (said[name] ||= []).push(value) })
    assert.deepEqual(await shell.exited, [])
    const [results, around, known] = said.after[0]
    assert.equal(said.before[0][2], 0, "nobody was looking")
    assert.equal(results[results.length - 1], IDS.past)
    assert.ok(known > 0)
    assert.deepEqual(around.find(([id]) => id === IDS.dal), [IDS.dal, "LIVE", 5])
    assert.ok(around.every(([id]) => id !== IDS.car))
    assert.ok((said.goal ?? []).every(id => id === IDS.car), "only our own goals count")
    const back = ["2026-12-19", "2026-12-12", "2026-12-05"].map(date => league.looks["schedule/" + date] ?? 0)
    assert.deepEqual(back, [1, 1, 0], "two weeks back")
    league.stop()
  })

  test("without a team, the schedule is there for whoever looks, and as far as they look, both ways", async () => {
    const league = await openLeague(), said = {}
    const shell = run(`
    Feed { id: feed; ${feedOptions(league.base, { beat: 300, cache: "calendar" })} }
    function look(name) {
      say(name, [feed.games.length > 0, !!feed.find("${IDS.far}"), feed.season.end, feed.season.knows("2026-12-01"),
        feed.nextGames.map(g => g.id)])
    }
    Timer { interval: 500; running: true; onTriggered: { root.look("alone"); feed.browsing = true } }
    Timer { interval: 1500; running: true; onTriggered: {
      root.look("looking")
      feed.season.reach("2026-12-01", "2027-01-31")
    } }
    Timer { interval: 2300; running: true; onTriggered: {
      root.look("further")
      feed.keep(feed.find("${IDS.far}"))
      feed.settings = { games: { "${IDS.far}": true, "${IDS.moved}": true } }
      feed.refresh()
    } }
    Timer { interval: 3500; running: true; onTriggered: { root.look("followed"); Qt.quit() } }`,
    { onSaid: (name, value) => said[name] = value })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(said.alone, [false, false, "", false, []])
    assert.deepEqual(said.looking, [true, false, "", false, []])
    assert.deepEqual(said.further, [true, true, "2027-01-30", true, []])
    assert.deepEqual(said.followed[4], [IDS.far, IDS.moved], "both, the one that moved from the league")
  })

  test("asks for a week again only when it can have changed, also after a restart", async () => {
    const league = await openLeague(), cache = "season", known = []
    const open = ms => run(`
    Feed { id: feed; browsing: true; ${feedOptions(league.base, { cache })} }
    Timer { interval: 300; running: true; onTriggered: feed.season.reach("2026-12-05", "2027-01-30") }
    Timer { interval: ${ms}; running: true; onTriggered: {
      root.say("", [feed.season.games.length, feed.season.knows("2027-01-29")])
      Qt.quit()
    } }`, { onSaid: (name, value) => known.push(value) }).exited
    const weeks = () => Object.keys(league.looks).filter(page => page.startsWith("schedule/"))
      .reduce((all, page) => all + league.looks[page], 0)
    // Long enough for the file to be written.
    assert.deepEqual(await open(7000), [])
    const first = weeks()
    assert.deepEqual(await open(4500), [])
    league.stop()
    assert.equal(first, 8, "from a week in November to the last in January")
    assert.equal(weeks() - first, 1, "only the current one")
    assert.deepEqual(known[0], known[1])
    assert.ok(known[0][1])
  })

  test("changes logos when another era is picked, and keeps those too", async () => {
    const league = await openLeague(), logos = []
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { settings: { teams: ["CAR"] }, cache: "eras" })}
      onSavedLogosChanged: root.say("logo", kit("CAR").logo)
    }
    Timer { interval: 1500; running: true; onTriggered: feed.settings = { teams: ["CAR"], logos: "80s" } }
    Timer { interval: 3500; running: true; onTriggered: Qt.quit() }`,
    { onSaid: (name, value) => logos.push(value.split("/").pop()) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual([...new Set(logos.filter(Boolean))], ["CAR.svg", "HFD_19791980-19911992.svg"])
  })

  test("looks further into a game only while it's open", async () => {
    const league = await openLeague(), seen = []
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { settings: { teams: ["CAR"] }, cache: "details" })}
      onDetailsChanged: root.say("details", details && [details.id, details.tv.length, details.form.away.join("")])
    }
    Timer { interval: 700; running: true; onTriggered: { feed.watching = "${IDS.next}"; feed.watching = "${IDS.bos}" } }
    Timer { interval: 1700; running: true; onTriggered: feed.watching = "" }
    Timer { interval: 1900; running: true; onTriggered: feed.watching = "${IDS.next}" }
    Timer { interval: 2900; running: true; onTriggered: Qt.quit() }`,
    { onSaid: (name, value) => seen.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(seen, [null, [IDS.bos, 0, ""], null, [IDS.next, 1, "LW"]], "the last one opened, whole or in part")
  })

  test("asks again soon for what didn't come, and shows the lineups without the record book", async () => {
    const looks = {}, seen = []
    const lineup = team => `**${team} projected lineup**\n\nA B -- C D -- E F\n\n`
    const answers = {
      landing: { id: Number(IDS.next), gameState: "FUT", awayTeam: { id: 1, abbrev: "CAR" },
        homeTeam: { id: 2, abbrev: "BOS" } },
      "right-rail": {}, videos: { items: [] },
      "nhl-lineup-projections-2026-27-season": { parts: [{
        type: "markdown", content: "## **HURRICANES at BRUINS**\n\n" + lineup("Hurricanes") + lineup("Bruins")
      }] }
    }
    const league = await listen(({ url }, response) => {
      const page = url.split("?")[0].split("/").pop()
      looks[page] = (looks[page] || 0) + 1
      const fails = !answers[page] || (["landing", "videos"].includes(page) && looks[page] === 1)
      if (fails) return response.writeHead(503).end()
      response.end(JSON.stringify(answers[page]))
    })
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { settings: { teams: ["CAR"], autoRefresh: false }, cache: "retry", beat: 400 })}
      watching: "${IDS.next}"
    }
    Timer { interval: 3500; running: true; onTriggered: {
      const { lineups, meetings } = feed.almanac.preview ?? {}
      root.say("end", [feed.details?.id, feed.videos, lineups?.home.forwards.length, meetings])
      Qt.quit()
    } }`, { onSaid: (name, value) => seen.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(seen, [[IDS.next, { away: [], home: [] }, 1, { season: null, playoffs: null }]])
    assert.deepEqual([looks.landing, looks.videos], [2, 3], "and no more once it's there")
  })

  test("without updates in the background, only what's open keeps up", async () => {
    for (const open of ["onScreen: open", "browsing: open", `listening: open ? "${IDS.dal}" : ""`]) {
      const league = await openLeague(), counts = [], games = [IDS.car, IDS.dal]
      const settings = { teams: ["CAR"], autoRefresh: false }
      const count = () => games.map(id => league.looks[`gamecenter/${id}/play-by-play`] ?? 0)
        .concat(league.looks["score/" + day] ?? 0).reduce((a, b) => a + b)
      const shell = run(`
      property bool open: false
      Feed {
        ${feedOptions(league.base, { settings, cache: open.slice(0, 8), beat: 400 })}
        ${open.replace("open", "root.open")}
      }
      Timer { interval: 1000; running: true; onTriggered: { root.say("", 0); root.open = true } }
      Timer { interval: 3500; running: true; onTriggered: root.open = false }
      Timer { interval: 4100; running: true; onTriggered: root.say("", 0) }
      Timer { interval: 5500; running: true; onTriggered: { root.say("", 0); Qt.quit() } }`,
      { onSaid: () => counts.push(count()) })
      assert.deepEqual(await shell.exited, [])
      league.stop()
      const [before, during, after] = counts
      assert.equal(before, 0, "nothing by itself")
      assert.ok(during >= 3, `${open}: ${during} looks`)
      assert.equal(after, during, "and quiet again")
    }
  })

  test("holds the news back as long as it's told to, in order, but not the first look", async () => {
    const league = await openLeague(), seen = []
    const shell = run(`
    property real begun: Date.now()
    Feed {
      id: feed
      ${feedOptions(league.base, { beat: 400, cache: "delay", settings: { teams: ["CAR"], delay: 2 } })}
      function tell(what) { root.say("", [what, Date.now() - root.begun, waiting.length]) }
      onUpdated: if (!root.known && readings["${IDS.car}"]) { root.known = true; tell("known") }
      onGoal: tell("goal")
      onFinished: { tell("finished"); Qt.quit() }
    }
    property bool known: false
    Timer { interval: 12000; running: true; onTriggered: Qt.quit() }`, { onSaid: (name, value) => seen.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(seen.map(([what]) => what), ["known", "goal", "finished"])
    const [[, known], [, goal, waiting]] = seen
    // Up to a second less, as it goes by whole ones.
    assert.ok(goal - known > 1000, `the goal came ${goal - known} ms after the first look`)
    assert.ok(waiting > 0, "with the next ones here already")
  })

  test("shows a goal before its delay is over, while the clock stands where it was scored", async () => {
    let looks = 0, scored = 0
    const league = await listen(({ url }, response) => {
      const page = { ...car(1), clock: { secondsRemaining: 600, running: false }, plays: [] }
      if (url === "/v1/schedule/now") return response.end(JSON.stringify({ gameWeek: [{ date: day, games: [page] }] }))
      if (!url.endsWith("/play-by-play")) return response.writeHead(404).end()
      if (++looks > 1) {
        scored ||= Date.now()
        page.homeTeam.score++
        page.plays = [{ eventId: 1, typeDescKey: "goal", timeInPeriod: "10:00", timeRemaining: "10:00",
          periodDescriptor: { number: 3, periodType: "REG" }, details: { eventOwnerTeamId: 2 } }]
      }
      response.writeHead(200, { ETag: `"${Math.min(looks, 2)}"`, "Cache-Control": "max-age=1" })
      response.end(JSON.stringify(page))
    })
    const seen = []
    const shell = run(`
    Feed {
      ${feedOptions(league.base, { beat: 400, cache: "early", settings: { teams: ["CAR"], delay: 30 } })}
      onGoal: { root.say("goal", Date.now()); Qt.quit() }
    }
    Timer { interval: 8000; running: true; onTriggered: Qt.quit() }`, { onSaid: (name, value) => seen.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.equal(seen.length, 1, "it came up, long before its 30 seconds")
    assert.ok(seen[0] - scored < 4000, `${seen[0] - scored} ms after the league had it`)
  })

  test("a goal that's waiting goes up as soon as the clock gets to its stop", async () => {
    let looks = 0
    const league = await listen(({ url }, response) => {
      const page = { ...car(1), clock: { secondsRemaining: 600, running: true }, plays: [] }
      if (url === "/v1/schedule/now") return response.end(JSON.stringify({ gameWeek: [{ date: day, games: [page] }] }))
      if (!url.endsWith("/play-by-play")) return response.writeHead(404).end()
      // Seen 30 seconds behind, so 10:30 counting. The next copy has a whistle and goal 4 seconds on.
      if (++looks > 1) {
        page.clock = { secondsRemaining: 626, running: false }
        page.homeTeam.score++
        page.plays = [{ eventId: 1, typeDescKey: "goal", timeInPeriod: "9:34", timeRemaining: "10:26",
          periodDescriptor: { number: 3, periodType: "REG" }, details: { eventOwnerTeamId: 2 } }]
      }
      response.writeHead(200, { ETag: `"${Math.min(looks, 2)}"`, "Cache-Control": "max-age=1" })
      response.end(JSON.stringify(page))
    })
    const seen = []
    const shell = run(`
    Feed {
      ${feedOptions(league.base, { beat: 400, cache: "wake", settings: { teams: ["CAR"], delay: 30 } })}
      onGoal: { root.say("goal", Date.now()); Qt.quit() }
    }
    property real begun: Date.now()
    Component.onCompleted: root.say("begun", begun)
    Timer { interval: 12000; running: true; onTriggered: Qt.quit() }`, { onSaid: (name, value) => seen.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.equal(seen.length, 2, "it came up, long before its delay was over")
    assert.ok(seen[1] - seen[0] > 2000, "and not before our clock got there")
  })

  test("a delay changed in mid-game applies at once", async () => {
    const league = await openLeague(), seen = []
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { beat: 400, cache: "moved", settings: { teams: ["CAR"], delay: 60 } })}
      function look(what) {
        const game = readings["${IDS.car}"]
        root.say(what, [waiting.length, game.home.score, game.clock?.[0].since, game.taken])
      }
    }
    Timer { interval: 4000; running: true; onTriggered: {
      feed.look("before")
      feed.settings = { teams: ["CAR"], delay: 0 }
      feed.look("at once")
    } }
    Timer { interval: 6500; running: true; onTriggered: { feed.look("after"); Qt.quit() } }`,
    { onSaid: (name, value) => seen.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    const [[waiting, score, since, taken], [, , replanned, moved], [, later]] = seen
    assert.ok(waiting > 0 && replanned > since, "planned anew")
    assert.equal(taken - moved, 60000)
    assert.ok(later > score, `the goal that was waiting is up: ${score} then ${later}`)
  })

  test("both feeds at the same moment: every game moves on, the one on the scorebug too", async () => {
    // A copy every 2 seconds, stamped with when it runs out, as the league's are.
    const PERIOD = 2000, seen = []
    const league = await listen(({ url }, response) => {
      const mark = Math.floor(Date.now() / PERIOD), score = mark % 60
      const cars = game(IDS.car, "NYR", "CAR", -2, "LIVE", 0, score, 900)
      const games = [cars, game(IDS.bos, "BOS", "TOR", -2, "LIVE", 0, score, 900)]
      const page = url === "/v1/schedule/now" ? { gameWeek: [{ date: day, games }] }
        : url.endsWith("/play-by-play") ? { ...cars, plays: [] } : url.startsWith("/v1/score/") ? { games } : null
      const stamp = ((mark + 1) * PERIOD / 1000).toString(16)
      response.writeHead(page ? 200 : 404, { "Cache-Control": "max-age=1", ETag: `W/"${stamp}--gzip"` })
      // The scores are always in last.
      setTimeout(() => response.end(JSON.stringify(page)), url.startsWith("/v1/score/") ? 500 : 0)
    })
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { beat: 1000, cache: "both", settings: { teams: ["CAR", "TOR"], delay: 3 } })}
      onGoal: game => root.say("goal", { team: game.home.abbrev, taken: game.taken })
    }
    Timer { interval: 12000; running: true; onTriggered: { root.say("on", feed.currentId); Qt.quit() } }`,
    { onSaid: (name, value) => seen.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.equal(seen.pop(), IDS.car)
    const goals = scorer => seen.filter(({ team }) => team === scorer).length
    assert.ok(goals("CAR") >= 2 && goals("TOR") >= 2, `${goals("CAR")} for CAR, ${goals("TOR")} for TOR`)
    for (const { taken } of seen) assert.equal((taken - 3000) % PERIOD, 0, "a stamp says exactly when")
  })

  test("news that keeps coming in doesn't hold up what's due", async () => {
    let count = 0
    const shell = run(`
    Feed { id: feed; ${feedOptions("http://127.0.0.1:1", { settings: { teams: ["CAR"] }, cache: "flood" })} }
    property var shown: []
    property int n: 0
    function reading(score) {
      return { id: "${IDS.car}", state: "LIVE", period: 1, seconds: 900, running: true, intermission: false,
        away: { abbrev: "NYR", score: 0 }, home: { abbrev: "CAR", score }, periodType: "REG", situation: null }
    }
    Connections {
      target: feed
      function onGoal(game) { root.shown.push(game.home.score) }
    }
    // Late for every second, as on a busy computer: always just before the release gets its turn.
    Timer { interval: 20; repeat: true; running: true; onTriggered: {
      const until = Date.now() + 15
      while (Date.now() < until);
      feed.receive([reading(Math.floor(root.n++ / 60))], "scores", Date.now())
    } }
    Timer { interval: 6500; running: true; onTriggered: { root.say("shown", root.shown.length); Qt.quit() } }`,
    { onSaid: (name, value) => { count = value } })
    assert.deepEqual(await shell.exited, [])
    assert.ok(count >= 3, `${count} goals came up`)
  })

  // This one publishes every 2 seconds and says so, and hands out the old copy
  // for a moment after each change.
  test("sees every copy the league publishes, soon, in few requests", async () => {
    const PERIOD = 2000
    let requests = 0
    const league = await listen(({ url }, response) => {
      if (url === "/v1/schedule/now") {
        return response.end(JSON.stringify({ gameWeek: [{ date: day, games: [car(1)] }] }))
      }
      if (!url.endsWith("/play-by-play")) return response.writeHead(404).end()
      const now = Date.now(), isOld = now % PERIOD < 50 && requests > 0
      const n = Math.floor(now / PERIOD) - (isOld ? 1 : 0), age = isOld ? 0 : Math.floor((now % PERIOD) / 1000)
      requests++
      response.writeHead(200, { "Cache-Control": "max-age=1, s-maxage=1", ETag: `W/"${n}"`, ...(age && { Age: age }) })
      response.end(JSON.stringify({ ...game(IDS.car, "NYR", "CAR", -2, "LIVE", 0, n % 90, 900), plays: [] }))
    })
    const { copy: copies } = await watch(league.base, 9000, { cache: "cadence" })
    league.stop()

    const scores = copies.map(copy => copy.score)
    assert.ok(copies.length >= 4, `${copies.length} copies`)
    assert.deepEqual(scores, scores.map((score, i) => (scores[0] + i) % 90), "none missed, none twice")
    for (const { at } of copies.slice(1)) assert.ok(at % PERIOD < 1400, `${at % PERIOD} ms late`)
    for (const { at, age } of copies) {
      // An age is in whole seconds, and can be one off if the reply came in just after the next.
      const off = (at - age) % 1000
      assert.ok(Math.min(off, 1000 - off) < 10, `${off} ms: a reading is from the second its copy was published`)
    }
    // The last one may not have come up yet.
    assert.ok(requests <= (copies.length + 1) * 2 + 1, `${requests} requests for ${copies.length} copies`)
  })

  test("says so once when a game is called off", async () => {
    let looks = 0
    const said = [], league = await listen(({ url }, response) => {
      if (url !== "/v1/schedule/now") return response.writeHead(404).end()
      const next = game(IDS.next, "CAR", "BOS", 5, "FUT")
      if (looks++) next.gameScheduleState = "PPD"
      response.end(JSON.stringify({ gameWeek: [{ date: day, games: [next] }] }))
    })
    const shell = run(`
    Feed { id: feed; ${feedOptions(league.base, { cache: "off", settings: { teams: ["CAR"] } })}
      onMoment: (game, kind) => root.say("moment", [kind, game.id, game.state]) }
    Timer { interval: 1200; repeat: true; running: true; onTriggered: feed.refresh() }
    Timer { interval: 4500; running: true; onTriggered: Qt.quit() }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.ok(looks >= 3, `${looks} looks`)
    assert.deepEqual(said, [["off", IDS.next, "PPD"]])
  })

  test("doesn't hurry, even if everything is out of date", async () => {
    let requests = 0
    const league = await listen(({ url }, response) => {
      const plays = url.endsWith("/play-by-play")
      if (plays) requests++
      response.writeHead(200, { "Cache-Control": "max-age=0", ETag: '"same"' })
      response.end(JSON.stringify(plays ? { ...car(1), plays: [] } : { gameWeek: [{ date: day, games: [car(1)] }] }))
    })
    await watch(league.base, 4000, { cache: "rude" })
    league.stop()
    assert.ok(requests >= 2 && requests <= 9, `${requests} requests in 4 seconds`)
  })

  test("looks players and teams up when they're opened, and makes do with half", async () => {
    const league = await openLeague(), said = {}
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { cache: "almanac", beat: 1000, settings: { teams: ["CAR"] } })}
      watching: "${IDS.next}"; person: "8475791"; club: "CAR"
    }
    Timer { interval: 2400; running: true; onTriggered: {
      const { milestones, player, team, preview } = feed.almanac
      root.say("first", { milestones, player: player.who, tracked: player.tracked, team: team.roster[0].who, preview })
      feed.person = ""
      root.say("closed", [feed.almanac.player])
      feed.person = "8475791"
      root.say("again", [feed.almanac.player.who])
      Qt.quit()
    } }`, { onSaid: (name, value) => { said[name] = value } })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    const { milestones, ...first } = said.first
    assert.deepEqual(milestones.map(({ who, kind, now }) => [who, kind, now]), [["Hall", "assists", 499]])
    assert.deepEqual(first, {
      player: "Hall", tracked: [], team: "Hall",
      preview: { lineups: null, meetings: { season: { away: 1, home: 3, part: 0.25 }, playoffs: null } }
    })
    assert.deepEqual([said.closed, said.again], [[null], ["Hall"]], "kept for the next time")
  })

  test("has the game's page and the teams before they're opened, once, also after a restart", async () => {
    let league = await openLeague()
    let ahead = 0                       // times the game's page was asked for by when it's opened
    const open = async (cache, settings) => {
      const said = {}, looked = {}, shell = run(`
      Feed { id: feed; ${feedOptions(league.base, { cache, beat: 1000, settings })} }
      Timer { interval: 3000; running: true; onTriggered: {
        feed.hinted = "8475791"
        feed.almanac.club = "CAR"
        feed.watching = "${IDS.car}"
        // Before anything asked for by now can have come.
        Qt.callLater(() => root.say("at once", [feed.details?.id, feed.almanac.team?.roster[0].who]))
      } }
      Timer { interval: 3800; running: true; onTriggered: {
        feed.person = "8475791"
        root.say("player", feed.almanac.player?.who)
        Qt.quit()
      } }`, { onSaid: (name, value) => { said[name] = value; looked[name] = looks()[0] } })
      assert.deepEqual(await shell.exited, [])
      ahead = looked["at once"]
      return said
    }
    const ready = { "at once": [IDS.car, "Hall"], player: "Hall" }
    const pages = [`gamecenter/${IDS.car}/landing`, "roster/CAR/current", "player/8475791/landing"]
    const looks = () => pages.map(page => league.looks[page] ?? 0)
    assert.deepEqual(await open("early", { teams: ["CAR"] }), ready)
    assert.deepEqual(looks(), [1, 1, 1])
    assert.deepEqual(await open("early", { teams: ["CAR"] }), ready)
    assert.deepEqual(looks(), [1, 1, 1], "all from disk")
    // It started two hours ago, and is still on.
    league.stop()
    league = await openLeague()
    const file = path.join(scratch, "early/pages/game-" + IDS.car)
    fs.writeFileSync(file, fs.readFileSync(file, "utf8").replace(/^\d+/, Date.now() - 3 * 3600000))
    assert.deepEqual(await open("early", { teams: ["CAR"] }), ready)
    assert.deepEqual([ahead, ...looks()], [1, 1, 0, 0], "its page again, being from before the game")
    const { "at once": [game, player] } = await open("not early", { teams: ["CAR"], autoRefresh: false })
    league.stop()
    assert.ok(!game && !player, "nothing ahead of time without updates in the background")
  })

  test("fetches a picture once, again only if it changed, and only keeps pictures", async () => {
    const asked = [], png = Buffer.from("89504e470d0a1a0a", "hex")
    let unchanged = 0
    const server = await listen(({ url, headers }, response) => {
      asked.push(url)
      if (Date.parse(headers["if-modified-since"]) > 0) { unchanged++; response.writeHead(304).end(); return }
      response.end(url.endsWith(".png") ? png : "<html>sorry</html>")
    })
    const look = async () => {
      const said = []
      const shell = run(`
      Traffic { id: line; protocols: "=http"; beat: 10000 }
      Album {
        id: album
        cacheDir: "${scratch}/album"; traffic: line
        Component.onCompleted: ["/a/1.png", "/a/1.png", "/b/2.png", "/c"].forEach(path => want("${server.base}" + path))
      }
      Timer { interval: 1500; running: true; onTriggered: {
        root.say("saved", Object.values(album.saved))
        Qt.quit()
      } }`, { onSaid: (name, value) => said.push(value) })
      assert.deepEqual(await shell.exited, [])
      return said[0].map(file => file.split("/pictures/")[1]).sort()
    }
    assert.deepEqual(await look(), ["a_1.png", "b_2.png"])
    assert.deepEqual(asked.splice(0).sort(), ["/a/1.png", "/b/2.png", "/c"])
    assert.deepEqual(await look(), ["a_1.png", "b_2.png"])
    assert.deepEqual(asked.splice(0), ["/c"], "the rest from disk")
    const file = path.join(scratch, "album/pictures/a_1.png"), lastMonth = new Date(Date.now() - 30 * 24 * 3600000)
    fs.utimesSync(file, lastMonth, lastMonth)
    assert.deepEqual(await look(), ["a_1.png", "b_2.png"], "an old one is still of use")
    assert.deepEqual(asked.sort(), ["/a/1.png", "/c"])
    assert.equal(unchanged, 1)
    assert.ok(Date.now() - fs.statSync(file).mtimeMs < 60000, "and good for another week when it hasn't changed")

    server.stop()
  })

  test("keeps the disk within bounds: too old goes, then the longest unseen", () => {
    const dir = path.join(scratch, "bounds"), left = () => fs.readdirSync(dir + "/pictures").sort()
    fs.mkdirSync(dir + "/pictures", { recursive: true })
    const add = (name, days) => {
      const seen = new Date(Date.now() - days * 24 * 3600000)
      fs.writeFileSync(`${dir}/pictures/${name}`, "x".repeat(1000))
      fs.utimesSync(`${dir}/pictures/${name}`, seen, new Date())
    }
    ["a", "b", "c", "d"].forEach((name, i) => add(name, 1 + 10 * i))
    add("not ours", 99)
    fs.mkdirSync(dir + "/pages")
    ;[["team-CAR", 1], ["player-1", 8], ["notes", 99]].forEach(([name, days]) => {
      const at = new Date(Date.now() - days * 24 * 3600000)
      fs.writeFileSync(`${dir}/pages/${name}`, "x".repeat(50))
      fs.utimesSync(`${dir}/pages/${name}`, at, at)
    })
    fs.writeFileSync(dir + "/league.json", "x".repeat(500))
    const tidy = (max, days) => execFileSync("sh",
      [path.join(__dirname, "../../data/storage.sh"), dir, "tidy", max, days], { encoding: "utf8" }).split("\n")
    assert.ok(!tidy(1e6, 0).some(line => line.startsWith("gone")), "for ever")
    assert.deepEqual(tidy(1e6, 30).slice(0, 4), ["gone d", "pictures 4000", "logos 0", "league 600"])
    assert.deepEqual(fs.readdirSync(dir + "/pages").sort(), ["notes", "team-CAR"], "a page is good for a week")
    assert.deepEqual(tidy(2600, 30).slice(0, 2), ["gone c", "pictures 3000"], "with room for two")
    assert.deepEqual(left(), ["a", "b", "not ours"])
  })

  test("clears what's on disk, but nothing of anybody else's, and fetches it anew", async () => {
    const league = await openLeague(), said = [], dir = path.join(scratch, "clearing")
    fs.mkdirSync(dir + "/pictures", { recursive: true })
    fs.writeFileSync(dir + "/pictures/old.png", "x".repeat(5000000))
    fs.writeFileSync(dir + "/notes.txt", "mine")
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { settings: { teams: ["CAR"] }, cache: "clearing" })}
      storage.onUsedChanged: root.say("used", storage.used.pictures)
      storage.onCleared: root.say("logos", Object.keys(savedLogos).length)
    }
    Timer { interval: 1500; running: true; onTriggered: feed.storage.clear() }
    Timer { interval: 4000; running: true; onTriggered: {
      root.say("logos", Object.keys(feed.savedLogos).length)
      Qt.quit()
    } }`,
    { onSaid: (name, value) => said.push([name, value]) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    const seen = name => said.filter(([key]) => key === name).map(([, value]) => value)
    assert.deepEqual([...new Set(seen("used"))], [5000000, 0])
    const [none, again] = seen("logos")
    assert.ok(none === 0 && again > 30, `${none} logos, then ${again}`)
    assert.deepEqual(fs.readdirSync(dir).sort(), ["league.json", "logos", "notes.txt"])
  })

  test("the clock on the screen changes on the second, whenever a reading comes in", async () => {
    const league = await openLeague(), seen = []
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(league.base, { beat: 700, cache: "ticks", settings: { teams: ["CAR"], delay: 2 } })}
      onUpdated: dial.game = readings[currentId] ?? null
    }
    GameClock {
      id: dial
      shown: true
      readonly property int digits: Math.ceil(seconds - 0.001)
      onDigitsChanged: root.say("digits", [Date.now() % 1000, digits])
    }
    Timer { interval: 7000; running: true; onTriggered: Qt.quit() }`, { onSaid: (name, value) => seen.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.ok(seen.length > 3, "it runs")
    // The first is as the game comes up. Qt's timers can be 5% early.
    for (const [at] of seen.slice(1)) assert.ok(at < 300 || at >= 940, `${at} ms into the second`)
  })

  test("a live game goes first, what's open next, and the rest in between", async () => {
    const asked = [], started = [], said = []
    const server = await listen(({ url }, response) => {
      asked.push(url)
      started.push(Date.now())
      response.end("ok")
    })
    const shell = run(`
    Traffic { id: line; protocols: "=http"; beat: 2000; most: 6 }
    component Ask: Fetch { traffic: line; function go(page) { get("${server.base}/" + page) } }
    Ask { id: quiet; rank: Traffic.Quiet }
    Ask { id: other; rank: Traffic.Quiet }
    Ask { id: open }
    Ask { id: many }
    Ask { id: late }
    Ask { id: live; rank: Traffic.Live }
    Component.onCompleted: {
      line.sent = Array(3).fill(Date.now())
      quiet.go("quiet")
      other.go("nobody's")
      other.go("quieter")
      open.go("open")
      many.get(["${server.base}/many", "${server.base}/more"])
      late.go("full")
      live.go("live")
      root.say("line", line.line.length)
    }
    Timer { interval: 1500; running: true; onTriggered: {
      root.say("line", line.line.length)
      line.sent = []
    } }
    Timer { interval: 3500; running: true; onTriggered: {
      root.say("line", line.log.reduce((sum, { requests, bytes }) => sum + requests + bytes, 0))
      Qt.quit()
    } }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    server.stop()
    assert.deepEqual(said.slice(0, 2), [3, 3], "no more than six in a minute, but for the live one")
    assert.equal(said[2], 7 + 7 * 2, "each is counted, with its two bytes")
    assert.deepEqual(asked.slice(0, 4).sort(), ["/live", "/many", "/more", "/open"])
    assert.deepEqual(asked.slice(4), ["/full", "/quiet", "/quieter"])
    assert.ok(started[6] - started[5] > 300, "the quiet ones apart")
  })

  test("what was downloaded is still known after a restart", async () => {
    const league = await openLeague(), dir = path.join(scratch, "usage"), file = path.join(dir, "usage.json")
    const old = { at: Date.now() - 3 * 3600000, kind: "videos", requests: 2, bytes: 500 }
    fs.mkdirSync(dir)
    fs.writeFileSync(file, JSON.stringify({ log: [old] }))
    const shell = run(`
    Feed { ${feedOptions(league.base, { beat: 200, settings: { teams: ["CAR"] }, cache: "usage" })} }
    Timer { interval: 3000; running: true; onTriggered: Qt.quit() }`)
    assert.deepEqual(await shell.exited, [])
    league.stop()
    const { log } = JSON.parse(fs.readFileSync(file, "utf8"))
    assert.deepEqual(log[0], old)
    assert.ok(log.some(({ kind, bytes }) => kind === "schedule" && bytes > 0), "and the new with it")
  })

  test("the league says it's too much: nobody asks for a while", async () => {
    const asked = [], said = []
    const server = await listen(({ url }, response) => {
      asked.push(url)
      response.writeHead(asked.length === 1 ? 429 : 200).end("ok")
    })
    const shell = run(`
    Traffic { id: line; protocols: "=http"; beat: 200 }
    Fetch {
      id: live
      traffic: line; rank: Traffic.Live
      onDone: output => { root.say("done", output); if (output) Qt.quit(); else get("${server.base}/again") }
      Component.onCompleted: get("${server.base}/first")
    }
    Timer { interval: 900; running: true; onTriggered: root.say("still", live.inLine) }
    Timer { interval: 5000; running: true; onTriggered: Qt.quit() }`,
    { onSaid: (name, value) => said.push([name, value]) })
    assert.deepEqual(await shell.exited, [])
    server.stop()
    assert.deepEqual(said, [["done", ""], ["still", true], ["done", "ok"]])
  })

  test("a page closed before its answer came is right when it's opened again", async () => {
    const said = []
    const server = http.createServer((request, response) => setTimeout(() => response.end(request.url), 600))
    await new Promise(resolve => server.listen(0, "127.0.0.1", resolve))
    const shell = run(`
    Lookup {
      id: page
      topic: "a"
      traffic: Traffic { protocols: "=http"; beat: 10000 }
      pages: topic => ["http://127.0.0.1:${server.address().port}/" + topic]
      read: text => text + " for " + topic
      onValueChanged: root.say("value", value)
    }
    Timer { interval: 200; running: true; onTriggered: page.topic = "" }
    Timer { interval: 1200; running: true; onTriggered: page.topic = "a" }
    Timer { interval: 1400; running: true; onTriggered: page.topic = "b" }
    Timer { interval: 4000; running: true; onTriggered: Qt.quit() }`,
    { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    server.close()
    assert.deepEqual(said.filter(Boolean), ["/b for b"])
  })

  test("what isn't open is asked for a minute apart at the soonest, also the page just closed", async () => {
    const asked = [], said = {}
    const server = await listen(({ url }, response) => {
      asked.push(url)
      response.writeHead(url === "/a" ? 200 : 500).end(url)
    })
    const shell = run(`
    Lookup {
      id: page
      topic: "a"; early: ["a", "b"]; retry: 200
      traffic: Traffic { protocols: "=http"; beat: 500 }
      pages: topic => ["${server.base}/" + topic]
      read: text => text || null
    }
    Timer { interval: 700; running: true; onTriggered: { page.open = false; page.earlySince = Date.now() } }
    Timer { interval: 2000; running: true; onTriggered: root.say("soon", 0) }
    Timer { interval: 4500; running: true; onTriggered: { root.say("later", 0); Qt.quit() } }`,
    { onSaid: name => { said[name] = asked.slice().sort() } })
    assert.deepEqual(await shell.exited, [])
    server.stop()
    assert.deepEqual(said, { soon: ["/a", "/b"], later: ["/a", "/a", "/b", "/b"] })
  })

  test("a logo is asked for once somebody shows it, and one that failed when there's a new one", async () => {
    const asked = [], said = []
    const server = await listen(({ url }, response) => {
      asked.push(url)
      const isThere = !url.includes("BOS")
      response.statusCode = isThere ? 200 : 404
      response.end(isThere ? "<svg/>" : "")
    })
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions(server.base, { cache: "logos" })}
    }
    function show(...logos) {
      logos.forEach(logo => feed.oldKit({ logo, primary: "", accent: "" }))
      root.say("shown", [feed.kit("CAR").logo, feed.oldKit({ logo: "nhl/HFD_1", primary: "", accent: "" }).logo])
    }
    Timer { interval: 500; running: true; onTriggered: root.show("", "nhl/BOS_1") }
    Timer { interval: 2500; running: true; onTriggered: root.show("nhl/BOS_1") }
    Timer { interval: 4000; running: true; onTriggered: Qt.quit() }`,
    { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    server.stop()
    assert.deepEqual(said[0], ["", ""], "never the league's own address")
    assert.deepEqual(said[1].map(logo => /^file:.*svg$/.test(logo)), [true, true])
    const times = name => asked.filter(url => url.includes(name)).length
    assert.deepEqual(["CAR", "HFD_1", "BOS_1"].map(times), [1, 1, 2])
  })

  test("with no way to the league it says so, and with nothing to show, that it's looking", async () => {
    const said = []
    const shell = run(`
    Feed {
      id: feed
      ${feedOptions("http://127.0.0.1:1", { cache: "nobody", settings: { teams: ["CAR"] } })}
    }
    function why() { root.say("why", [feed.whyEmpty(false, "none"), feed.whyEmpty(true, "none")]) }
    Component.onCompleted: why()
    Timer { interval: 1500; running: true; onTriggered: { root.why(); Qt.quit() } }`,
    { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    assert.deepEqual(said, [["loading", "none"], ["unreachable", "none"]])
  })
})
