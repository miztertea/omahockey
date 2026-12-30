// The real Director.qml on top of the real Feed.qml: what comes up, and when.
const { describe, test } = require("node:test"), assert = require("node:assert/strict")
const { run, feedOptions, atOnce } = require("../quickshell")
const { IDS, openLeague } = require("./league")

// Everything the director did in one pretend evening, by name. putAway hides
// the scorebug the first time it comes up.
async function evening(cache, { settings, putAway = false, reopen = false } = {}) {
  const league = await openLeague(), said = {}
  const options = { cache, beat: 400, settings: { teams: ["CAR", "BOS"], ...settings } }
  const shell = run(`
  property bool putAway: ${putAway}
  function look(name) {
    say(name, { shown: director.shown, game: director.game ? director.game.id : "",
      score: director.game ? director.game.home.score : -1 })
  }
  Feed { id: league; ${feedOptions(league.base, options)} }
  Director {
    id: director
    feed: league
    finalHold: 1500
    onShownChanged: {
      root.say("shown", shown)
      if (shown && root.putAway) { root.putAway = false; Qt.callLater(toggle) }
    }
    onCelebrateGoal: (side, big, both) => { root.say("goal", [side, big]); root.look("atGoal") }
    onCelebrateWin: (side, abbrev) => { root.say("win", [side, abbrev]); root.look("atWin") }
    onNotice: (kind, game, side) => root.say("notice", [kind, game.id, side].join(" ").trim())
    onListAlertChanged: if (listAlert) root.say("alert", game.id)
  }
  Timer { interval: 8500; running: true; onTriggered: {
    root.look("end")
    if (${reopen}) { director.toggle(); root.say("opened", director.mode) }
    Qt.quit()
  } }`,
  { onSaid: (name, value) => (said[name] ||= []).push(value) })
  assert.deepEqual(await shell.exited, [])
  league.stop()
  return { notice: [], ...said, end: said.end[0] }
}

describe("the director", { concurrency: atOnce, timeout: 120000 }, () => {
  test("up from puck drop to the horn, then on to the other game", async () => {
    const { shown, goal, atGoal, alert, win, atWin, end } = await evening("watching")
    assert.deepEqual(shown, [true], "comes up once and stays")
    assert.deepEqual(goal, [["home", true]], "only the goal in the game shown")
    assert.equal(atGoal[0].score, 3, "the score is up by the time it's celebrated")
    assert.deepEqual(alert, [IDS.car], "Boston's goal marks the button, and doesn't switch games")
    assert.deepEqual(win, [["home", "CAR"]])
    assert.equal(atWin[0].game, IDS.car, "the finished game stays up for its win")
    assert.deepEqual([end.shown, end.game], [true, IDS.bos])
  })

  test("put away, it's back for the favorite's goal and win only", async () => {
    const { shown, goal, win, end } = await evening("away", { putAway: true })
    assert.deepEqual(goal, [["home", true]])
    assert.deepEqual(win, [["home", "CAR"]])
    assert.deepEqual(shown.slice(0, 3), [true, false, true])
    assert.equal(end.shown, false, "gone after the win, not on to another game")
  })

  test("looked at and put away before the game, it still comes up for all of it", async () => {
    const league = await openLeague(), said = [], settings = { teams: ["EDM"] }
    const shell = run(`
    property bool looked: false
    Feed { id: league; ${feedOptions(league.base, { cache: "looked", beat: 400, settings })} }
    Director {
      id: director
      feed: league
      onGameChanged: if (!root.looked) { root.looked = true; Qt.callLater(() => { toggle(); toggle() }) }
      onShownChanged: root.say("shown", [shown, game.state])
    }
    Timer { interval: 5000; running: true; onTriggered: {
      root.say("for a moment", director.passing)
      Qt.quit()
    } }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(said, [[true, "PRE"], [false, "PRE"], [true, "LIVE"], false])
  })

  test("only the big moments", async () => {
    const { shown, goal, win, end } = await evening("moments", { settings: { teams: ["CAR"], show: "moments" } })
    assert.deepEqual(goal, [["home", true]])
    assert.deepEqual(win, [["home", "CAR"]])
    assert.deepEqual([shown, end.shown], [[true, false], false], "up from the goal till after the win")
  })

  test("opened after the game, it has the score or the next one", async () => {
    const opened = barFinal => evening("opened" + barFinal,
      { settings: { teams: ["CAR"], show: "moments", barFinal }, reopen: true })
    const [kept, dropped] = await Promise.all([opened(30), opened(0)])
    assert.deepEqual([kept.opened, dropped.opened], [["game"], ["next"]])
  })

  test("a loss is a big moment too, and nothing to celebrate", async () => {
    const { shown, win } = await evening("loss", { settings: { teams: ["NYR"], show: "moments" } })
    assert.deepEqual([shown, win], [[true, false], undefined])
  })

  test("overtime comes up", async () => {
    const settings = { teams: ["CAR", "DAL"], favorites: ["DAL"], show: "moments" }
    const { shown, end } = await evening("overtime", { settings })
    assert.deepEqual([shown, end.game], [[true], IDS.dal])
  })

  test("the panel opens on the next game too, and is only then looked into", async () => {
    const league = await openLeague(), said = []
    const shell = run(`
    Feed { id: league; watching: director.watching
      ${feedOptions(league.base, { settings: { teams: ["VAN"] }, cache: "panel" })} }
    Director { id: director; feed: league; onWatchingChanged: root.say("watching", watching) }
    Timer { interval: 1500; running: true; onTriggered: { director.toggleTray(); root.say("tray", director.trayOpen) } }
    Timer { interval: 1700; running: true; onTriggered: {
      director.pinned = true; director.toggle(); root.say("pinned", [director.shown, director.panelShown]) } }
    Timer { interval: 2200; running: true; onTriggered: {
      director.toggleTray(); root.say("closed", [director.pinned, director.panelShown]); Qt.quit() } }`,
    { onSaid: (name, value) => said.push([name, value]) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(said, [["watching", IDS.van], ["tray", true], ["pinned", [false, true]],
      ["watching", ""], ["closed", [false, false]]])
  })

  test("a round number is celebrated for a team of ours", async () => {
    const league = await openLeague(), said = []
    const shell = run(`
    Feed { id: league; ${feedOptions(league.base, { settings: { teams: ["CAR"] }, cache: "feat" })} }
    Director { id: director; feed: league; onCelebrateMilestone: (side, feat) => root.say("feat", [side, feat.who]) }
    Timer { interval: 1500; running: true; onTriggered: {
      const feats = [{ team: "NYR", who: "Fox" }, { team: "CAR", who: "Hall" }, { team: "CAR", who: "Aho" }]
      feats.forEach(feat => league.milestone(director.game, feat))
    } }
    Timer { interval: 2300; running: true; onTriggered: Qt.quit() }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(said, [["home", "Hall"], ["home", "Aho"]])
  })

  test("only for what's picked, and only for us", async () => {
    const league = await openLeague(), said = []
    const picked = { upGoals: false, upOvertime: false, upPowerPlay: true, upPeriod: true, upAgainst: true }
    const settings = { teams: ["CAR"], show: "moments", ...picked }
    const shell = run(`
    Feed { id: league; ${feedOptions(league.base, { beat: 60000, settings, cache: "picked" })} }
    Director { id: director; feed: league }
    property var steps: [
      () => league.goal(director.game, ["home"]), () => league.overtime(director.game),
      () => league.powerPlay(director.game, "away"), () => league.powerPlay(director.game, "home"),
      () => league.period(director.game), () => league.goal(director.game, ["away"])
    ]
    Timer { interval: 1500; running: true; onTriggered: {
      root.steps.forEach(step => { step(); root.say("up", director.shown); director.hide() })
      Qt.quit()
    } }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(said, [false, false, false, true, true, true])
  })

  test("never by itself", async () => {
    const { shown, end } = await evening("asked", { settings: { show: "asked" } })
    assert.deepEqual([shown, end.shown], [undefined, false])
  })

  const settings = {
    teams: ["CAR", "BOS", "EDM", "VAN", "TOR", "DAL"], favorites: ["CAR", "EDM", "VAN", "TOR", "DAL"],
    notifications: true, notifyAgainst: true
  }

  test("each notification once, for favorites", async () => {
    const { notice } = await evening("notices", { settings })
    assert.deepEqual(notice.sort(), [
      `against ${IDS.bos} away`, `final ${IDS.car} home`, `goal ${IDS.car} home`,
      `overtime ${IDS.dal}`,
      `soon ${IDS.edm}`, `soon ${IDS.van}`, `start ${IDS.edm}`
    ])
  })

  test("not before the game, if that's off", async () => {
    const { notice } = await evening("unannounced", { settings: { ...settings, notifySoon: 0 } })
    assert.deepEqual(notice.filter(what => what.startsWith("soon")), [])
  })

  test("and for anything else that's picked", async () => {
    const league = await openLeague(), said = []
    const picked = ["PowerPlay", "Kill", "Pulled", "Fight", "Milestone", "Off"].map(kind => ["notify" + kind, true])
    const settings = { teams: ["CAR"], notifications: true, ...Object.fromEntries(picked) }
    const shell = run(`
    Feed { id: league; ${feedOptions(league.base, { beat: 60000, settings, cache: "told" })} }
    Director { id: director; feed: league
      onNotice: (kind, game, side, about) => root.say("notice", [kind, side, about.who ?? about].join(" ").trim()) }
    Timer { interval: 1500; running: true; onTriggered: {
      const { game } = director
      league.powerPlay(game, "home")
      league.powerPlay(game, "away")
      league.moment(game, "pulled", "away", "")
      league.moment(game, "pulled", "away", "")
      league.moment(game, "fight", "", "Reaves – Carrier")
      league.moment(game, "fight", "", "Reaves – Carrier")
      league.moment(game, "break", "", game)
      league.milestone(game, { team: "CAR", who: "Hall" })
      league.moment(league.nextGames[0], "off", "", "")
      Qt.quit()
    } }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(said, ["powerPlay home", "kill home", "pulled away", "fight  Reaves – Carrier",
      "milestone home Hall", "off"])
  })

  test("none unless they're on", async () => {
    const { notice } = await evening("quiet", { settings: { ...settings, notifications: false } })
    assert.deepEqual(notice, [])
  })

  test("or a webhook is", async () => {
    const webhooks = [{ service: "json", on: true, address: "http://localhost/hockey", notifyAgainst: true }]
    const { notice } = await evening("hooked", { settings: { ...settings, notifications: false, webhooks } })
    assert.equal(notice.length, 7)
    const both = await evening("both", { settings: { ...settings, notifySoon: 0, webhooks } })
    assert.deepEqual(both.notice.sort(), notice.sort(), "and only once for the two of them")
  })

  test("any game in the lists can be opened, and then it's back to the one that's on", async () => {
    const league = await openLeague(), said = []
    const shell = run(`
    Feed { id: league; ${feedOptions(league.base, { settings: { teams: ["CAR", "OTT"] }, cache: "any" })} }
    Director { id: director; feed: league }
    property var steps: [
      () => director.select("${IDS.over}"), () => {}, () => director.select("${IDS.next}"),
      () => director.select("${IDS.car}"), () => director.select("2026029999"),
      () => { director.trayOpen = false; director.select("${IDS.car}") }, () => director.select("${IDS.car}", true)
    ]
    Timer { interval: 700; repeat: true; running: true; onTriggered: {
      if (!root.steps.length) return Qt.quit()
      root.steps.shift()()
      const { mode, nextGame, game, trayOpen } = director
      root.say("up", [mode === "next" ? nextGame.id : game ? game.id : "", trayOpen])
    } }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    const [, ...then] = said
    assert.deepEqual(then, [[IDS.over, true], [IDS.next, true], [IDS.car, true], [IDS.car, true],
      [IDS.car, false], [IDS.car, true]], "the one that's over once it's in, and none there isn't")
  })

  test("anybody else's game opens too, and is followed until it's put away", async () => {
    const league = await openLeague(), said = []
    const shell = run(`
    Feed { id: league; ${feedOptions(league.base, { beat: 300, settings: { teams: ["CAR"] }, cache: "guest" })} }
    Director { id: director; feed: league; onNotice: kind => root.say("notice", kind) }
    property var steps: [
      () => director.select("${IDS.bos}"), () => {}, () => director.select("${IDS.over}"), () => {},
      () => director.select("${IDS.van}"), () => director.togglePin(), () => director.hide(), () => {},
      () => director.trayOpen = false, () => {}
    ]
    Timer { interval: 700; repeat: true; running: true; onTriggered: {
      if (!root.steps.length) return Qt.quit()
      root.steps.shift()()
      const { mode, nextGame, game, shown, trayOpen } = director
      root.say("up", [mode === "next" ? nextGame.id : game ? game.id : "", shown, trayOpen, league.guest])
    } }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    const { bos, over, van } = IDS
    assert.deepEqual(said[1], [bos, true, false, bos], "it's on, so it's followed")
    assert.deepEqual(said[3], [over, true, true, over], "the recap")
    assert.deepEqual(said[4], [van, true, true, van], "the preview")
    assert.deepEqual(said[7], [van, false, true, van], "pinned, it stays on its game")
    assert.equal(said[9][3], "", "ours again")
    assert.equal(said.length, 10, "and nothing to be notified of")
  })

  test("a game followed for itself is like a favorite's, after your team's", async () => {
    const games = { [IDS.bos]: true }, settings = { teams: ["CAR"], games, notifications: true }
    const { shown, notice, atWin, end } = await evening("followed", { settings })
    assert.deepEqual([shown, atWin[0].game], [[true], IDS.car], "yours is up first")
    assert.ok(notice.includes(`goal ${IDS.bos} away`))
    assert.deepEqual([end.shown, end.game], [true, IDS.bos], "and then the other")
  })

  test("with its bell off, a favorite's game stays quiet", async () => {
    const settings = { teams: ["CAR"], games: { [IDS.car]: false }, notifications: true }
    const { shown, notice, win } = await evening("muted", { settings })
    assert.deepEqual([shown, notice, win], [undefined, [], undefined])
  })

  test("the one picked from the list stays till its end, and then it's the top one's turn", async () => {
    const league = await openLeague(), said = []
    const settings = { teams: ["BOS", "CAR", "DAL"] }
    const shell = run(`
    Feed { id: league; ${feedOptions(league.base, { beat: 400, settings, cache: "turns" })} }
    Director { id: director; feed: league; finalHold: 700
      onGameChanged: if (game) root.say("up", game.id) }
    Timer { interval: 1500; running: true; onTriggered: director.select("${IDS.car}") }
    Timer { interval: 8500; running: true; onTriggered: { root.say("shown", director.shown); Qt.quit() } }`,
    { onSaid: (name, value) => { if (said[said.length - 1] !== value) said.push(value) } })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(said, [IDS.bos, IDS.car, IDS.bos, true])
  })

  test("asked for after a restart, tonight's finished game comes back", async () => {
    const league = await openLeague(), said = []
    const shell = run(`
    Feed { id: league; ${feedOptions(league.base, { settings: { teams: ["OTT"], barFinal: 120 }, cache: "after" })} }
    Director { id: director; feed: league }
    Timer { interval: 1200; running: true; onTriggered: root.say("tray", director.toggleTray()) }
    Timer { interval: 2200; running: true; onTriggered: {
      root.say("up", [director.game ? director.game.id : "", director.shown, director.trayOpen])
      Qt.quit()
    } }`, { onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    league.stop()
    assert.deepEqual(said.pop(), [IDS.over, true, true])
  })

  // Games fed by hand: A is Carolina's and B is Boston's. Each step is a line of
  // QML, or a name to look under.
  async function byHand(settings, ...steps) {
    const looks = []
    const shell = run(`
    Feed { id: league; ${feedOptions("http://127.0.0.1:9", { settings: { autoRefresh: false, ...settings },
      cache: "hand" + Math.random() })} }
    Director { id: director; feed: league; onNotice: (kind, game) => root.notices.push(kind + " " + game.id) }
    property var notices: []
    readonly property string a: "2026020001"
    readonly property string b: "2026020002"
    function plan(id, minutes, state) {
      const [away, home] = id === a ? ["NYR", "CAR"] : ["TOR", "BOS"]
      return { id, away, home, state, day: "2026-12-28", start: Date.now() + minutes * 60000, tbd: false,
        awayScore: 0, homeScore: 0, extra: "", arena: "", tv: [] }
    }
    function set(...games) { league.now = Date.now(); league.schedule = games }
    function read(id, state, score = 0, more = {}) {
      const { away, home, start } = league.find(id), side = (abbrev, score) => ({ abbrev, score, shots: 0 })
      league.take([Object.assign({ id, state, start, away: side(away, 0), home: side(home, score), feed: "game",
        period: 1, periodType: "REG", maxRegulation: 3, seconds: 600, events: [], marks: [],
        taken: Date.now() }, more)])
    }
    function look() {
      const { shown, mode, trayOpen, passing, listAlert, subject } = director
      const about = { [a]: "A", [b]: "B" }[subject?.id] ?? ""
      root.say("look", { shown, mode, trayOpen, passing, listAlert, about, notices })
    }
    property var steps: [${steps.map(step => `() => { ${step} }`).join(",")}]
    Timer { interval: 350; repeat: true; running: true
      onTriggered: { if (root.steps.length) root.steps.shift()(); else Qt.quit() } }`,
    { onSaid: (name, value) => looks.push(value) })
    assert.deepEqual(await shell.exited, [])
    return looks
  }
  const both = { teams: ["CAR", "BOS"], favorites: ["CAR", "BOS"] }
  const bothOn = `set(plan(a, -60, "LIVE"), plan(b, -60, "LIVE")); read(a, "LIVE"); read(b, "LIVE")`

  test("a reminder comes once, also if it's asked for earlier", async () => {
    const at = minutes => `league.settings = Object.assign({}, league.settings, { notifySoon: ${minutes} });
      league.now = Date.now() + 1`
    const [{ notices }] = await byHand({ teams: ["CAR"], notifications: true, notifySoon: 15 },
      `set(plan(a, 10, "FUT"))`, at(30), at(60), "look()")
    assert.deepEqual(notices, ["soon " + IDS.car])
  })

  test("time put back on the clock doesn't start or end a period again", async () => {
    const kinds = ["notifyPeriod", "notifyBreak", "notifyOvertime", "notifyShootout"].map(key => [key, true])
    const settings = { teams: ["CAR"], show: "moments", upPeriod: true, upOvertime: true, notifications: true,
      ...Object.fromEntries(kinds) }
    const on = (period, periodType = "REG", intermission = false) =>
      `read(a, "LIVE", 0, ${JSON.stringify({ period, periodType, intermission })})`
    const live = `set(plan(a, -60, "LIVE"))`, rest = on(2, "REG", true)
    const [first, again] = await byHand(settings, live, on(1), on(2), "look(); director.hide()",
      rest, on(2), rest, "look()")
    assert.deepEqual([first.shown, again.shown], [true, false])
    assert.deepEqual(again.notices, ["period " + IDS.car, "break " + IDS.car])

    const [late] = await byHand(settings, live, on(2), rest, on(2), rest, on(3), "look()")
    assert.deepEqual(late.notices, ["break " + IDS.car, "period " + IDS.car], "the 2nd was on already")

    const [end] = await byHand(settings, live, on(3), on(4, "OT"), on(3), on(4, "OT"),
      on(5, "SO"), on(4, "OT"), on(5, "SO"), "look()")
    assert.deepEqual(end.notices, ["overtime " + IDS.car, "shootout " + IDS.car])
  })

  test("an open panel stays on its game, whatever happens in another", async () => {
    const [look] = await byHand({ ...both, show: "moments" }, bothOn,
      `director.select(a, true); director.togglePin(); director.toggle()`, `read(b, "LIVE", 1)`, "look()")
    assert.deepEqual([look.shown, look.trayOpen, look.about], [false, true, "A"])
  })

  test("and on the one it was opened before", async () => {
    const [before, started, live] = await byHand({ ...both, show: "moments", upStart: false },
      `set(plan(a, 30, "FUT"), plan(b, 3000, "FUT"))`, `director.toggle(); director.togglePin(); look()`,
      `league.now = Date.now() + 31 * 60000; look()`, `read(a, "LIVE")`, "look()")
    assert.deepEqual([before, started, live].map(({ mode, about }) => [mode, about]),
      [["next", "A"], ["next", "A"], ["game", "A"]])
  })

  test("putting away another's preview says nothing about tonight's", async () => {
    const [look] = await byHand({ ...both, show: "game" },
      `set(plan(a, 5, "PRE"), plan(b, 3000, "FUT")); read(a, "PRE")`, `director.select(b)`, `director.toggle()`,
      `read(a, "LIVE")`, "look()")
    assert.deepEqual([look.shown, look.passing, look.about], [true, false, "A"])
  })

  test("a goal that ends it comes up as a goal, if the win doesn't", async () => {
    const [look] = await byHand({ teams: ["CAR"], show: "moments", upWin: false }, bothOn,
      `read(a, "FINAL", 1)`, "look()")
    assert.deepEqual([look.shown, look.about], [true, "A"])
  })

  test("a reminder opens its own game", async () => {
    const [look] = await byHand(both, `set(plan(a, 40, "FUT"), plan(b, 45, "FUT"))`, `director.showGame(b)`, "look()")
    assert.deepEqual([look.shown, look.about], [true, "B"])
  })

  test("a favorite under a team without a bell is there from the start", async () => {
    const [look] = await byHand({ ...both, favorites: ["BOS"], show: "game" }, bothOn, "look()")
    assert.deepEqual([look.shown, look.passing, look.about], [true, false, "B"])
  })

  test("a demo leaves nothing behind", async () => {
    const [alert, pinned, next] = await byHand(both, `director.demo("alert")`, `director.demo("off")`, "look()",
      `director.demo("panel"); director.togglePin(); director.demo("off")`, "look()",
      `set(plan(a, 40, "FUT")); director.demo("final")`, `director.demo("next")`, `director.toggle()`,
      `director.toggle(); look()`)
    assert.equal(alert.listAlert, false)
    assert.equal(pinned.trayOpen, false)
    assert.deepEqual([next.mode, next.about], ["next", "A"])
  })

  test("fades a corrected clock in, but not a tick, a new game, or as it comes up", async () => {
    const said = []
    const shell = run(`
    QtObject {
      id: bug
      property var game: null
      property bool up: false
      property bool intermission: false
      readonly property bool live: !!game
      readonly property real clockSeconds: dial.seconds
      readonly property string clockLabel: String(Math.ceil(clockSeconds))
      property bool old: false
      property color ink: "black"
      property real unit: 1
      property real lettering: 0.74
    }
    GameClock { id: dial; game: bug.game; shown: bug.up }
    ClockText { id: face; bug: bug }
    function at(id, period, seconds, running) {
      bug.game = { id, period, seconds, running: !!running, state: "LIVE", taken: Date.now() }
    }
    property var steps: [
      ["first", () => at("a", 1, 600)],
      ["comes up", () => { at("a", 1, 590); bug.up = true }],
      ["put right", () => at("a", 1, 584)],
      ["put back", () => at("a", 1, 590)],
      ["another game", () => at("b", 1, 300)],
      ["another period", () => at("b", 2, 1200)],
      ["counting", () => at("b", 2, 1200, true)],
      ["gone", () => bug.up = false],
      ["back", () => { at("b", 2, 900); bug.up = true }],
      ["animations off", () => { Commons.Style.reduceMotion = true; at("b", 2, 700) }]
    ]
    property int step: 0
    Timer { id: look; interval: 60; onTriggered: root.say("", [root.steps[root.step++][0], face.fading]) }
    Timer {
      interval: 1400; repeat: true; running: true; triggeredOnStart: true
      onTriggered: if (root.step < root.steps.length) { root.steps[root.step][1](); look.restart() } else Qt.quit()
    }`, { imports: ['"scorebug/parts"'], onSaid: (name, value) => said.push(value) })
    assert.deepEqual(await shell.exited, [])
    assert.deepEqual(said.filter(([, fading]) => fading).map(([what]) => what), ["put right", "put back"])
    assert.equal(said.length, 10)
  })
})
