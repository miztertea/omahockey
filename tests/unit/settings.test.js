const test = require("node:test"), assert = require("node:assert/strict")
const fs = require("node:fs"), path = require("node:path")
const { load, root } = require("../load")
const Settings = load("lib/Settings.js")

const read = (raw, ...keys) => keys.map(key => Settings.read(raw)[key])

test("teams, and which are favorites", () => {
  const lists = raw => read(raw, "teams", "favorites")
  assert.deepEqual(lists(null), [[], []])
  assert.deepEqual(lists({ teams: "car, bos BOS xyz" }), [["CAR", "BOS"], ["CAR"]], "typed by hand")
  assert.deepEqual(lists({ teams: ["CAR", "BOS"], favorites: ["BOS", "TOR"] }), [["CAR", "BOS"], ["BOS"]])
  assert.deepEqual(lists({ teams: ["CAR"], favorites: [] }), [["CAR"], []])
})

test("anything odd falls back to the default", () => {
  const odd = { size: "huge", monitor: "<b>", notifyGoals: false }
  assert.deepEqual(read(odd, "size", "monitor", "notifyGoals", "autoRefresh"), ["medium", "", false, true])
  assert.deepEqual(["faceoff", "nope", "constructor", null].map(style => Settings.read({ style }).style),
    ["faceoff", "barnburner", "barnburner", "barnburner"])
  const answers = ["finalHold", "fullscreen", "notifySoon",
    "logos", "cacheLimit", "cacheDays", "barFinal"]
  const defaults = [90, "over", 15, "today", 100, 30, 30]
  assert.deepEqual(read({}, ...answers), defaults)
  for (const junk of [null, "<b>", 8, {}]) {
    assert.deepEqual(read(Object.fromEntries(answers.map(key => [key, junk])), ...answers), defaults, String(junk))
  }
  assert.deepEqual(read({ finalHold: "300", fullscreen: "behind", notifySoon: 0,
    logos: "80s", cacheLimit: "25", cacheDays: 0, barFinal: 0 }, ...answers),
    [300, "behind", 0, "80s", 25, 0, 0])
})

test("what the scorebug comes up for", () => {
  const up = raw => { const { show, moments } = Settings.read(raw); return [show, [...moments]] }
  const back = ["upStart", "upGoals", "upMilestone", "upOvertime", "upWin"]
  assert.deepEqual([{}, { show: "<b>" }, { show: "game", upLoss: true }].map(up), Array(3).fill(["game", back]))
  const picked = ["upGoals", "upMilestone", "upOvertime", "upWin", "upLoss"]
  assert.deepEqual(up({ show: "moments", upStart: "yes" }), ["moments", picked])
  assert.deepEqual(up({ show: "moments", upStart: true, upLoss: false }),
    ["moments", ["upStart", ...picked.slice(0, -1)]])
  assert.deepEqual(up({ show: "asked", upStart: true }), ["asked", []])
  assert.equal(Settings.read({ upLoss: false }).upLoss, false, "the picks are kept either way")
  assert.deepEqual([undefined, "30", 7].map(upFor => Settings.read({ upFor }).upFor), [12, 30, 12])
})

test("every design has its file", () => {
  for (const name of Object.values(Settings.DESIGNS)) {
    assert.ok(fs.existsSync(path.join(root, "scorebug/designs", name + ".qml")), name)
  }
})

test("place and size are bounded", () => {
  assert.deepEqual([{}, { x: -0.51239, edge: "bottom" }, { x: 7, edge: "left" }, { x: "<b>" }, { x: null }]
    .map(raw => read(raw, "x", "edge")), [[0, "top"], [-0.512, "bottom"], [1, "top"], [0, "top"], [0, "top"]])
  assert.deepEqual([undefined, null, "x", -1, 0.1, 9, "1.234"].map(Settings.cleanScale), [1, 1, 1, 1, 0.5, 3, 1.23])
  assert.deepEqual([{}, { size: "large" }, { size: "custom", scale: 1.6 }, { size: "large", scale: 2 }]
    .map(raw => Settings.sizeFactor(Settings.read(raw))), [1, 1.25, 1.6, 1.25])
})

test("the delay is a number of seconds, up to two minutes", () => {
  assert.deepEqual([undefined, null, "x", {}, -5, 0, "45", 30.4, 999].map(delay => Settings.read({ delay }).delay),
    [25, 25, 25, 25, 0, 0, 45, 30, 120])
})

test("how often to look is one of what's offered", () => {
  const { EVERY, EVERY_FIRST } = Settings, keys = Object.keys(EVERY)
  assert.deepEqual(Object.keys(EVERY_FIRST), keys)
  for (const key of keys) {
    const [low] = EVERY[key], first = EVERY_FIRST[key]
    assert.ok(EVERY[key].includes(first), key)
    assert.deepEqual([undefined, null, 0, -1, "x", String(low)].map(value => Settings.read({ [key]: value })[key]),
      [first, first, first, first, first, low])
  }
})

test("the default is in the middle of each slider", () => {
  const { EVERY, UP_FOR, FINAL_HOLDS, BAR_FINAL, MINUTES_BEFORE, CACHE_LIMITS, CACHE_DAYS } = Settings
  const sliders = { ...EVERY, upFor: UP_FOR, finalHold: FINAL_HOLDS, barFinal: BAR_FINAL,
    notifySoon: MINUTES_BEFORE, cacheLimit: CACHE_LIMITS, cacheDays: CACHE_DAYS }
  const first = Settings.read({})
  for (const [key, values] of Object.entries(sliders)) assert.equal(values[(values.length - 1) / 2], first[key], key)
})

test("what was offered before isn't looked at more often now", () => {
  const keys = ["everyStats", "everyVideos", "everySchedule", "everyStandings", "everyPages"]
  const before = [[1, 2, 5], [5, 10, 30], [15, 30, 60], [60, 180, 360], [30, 60, 180]]
  keys.forEach((key, i) => assert.deepEqual(before[i].map(value => Settings.read({ [key]: value })[key]),
    { everyStats: [1, 5, 5], everyStandings: [180, 180, 360] }[key] ?? before[i], key))
})

test("a webhook for another service starts over", () => {
  const config = Settings.read({ webhooks: [
    { id: "a", service: "discord", on: true, address: "https://discord.com/api/webhooks/1/a" }] })
  const [other] = Settings.read(Settings.changeHook(config, "a", { service: "slack" })).webhooks
  assert.deepEqual([other.service, other.on, other.address], ["slack", false, ""])
  const [same] = Settings.changeHook(config, "a", { service: "discord" }).webhooks
  assert.deepEqual([same.on, same.address], [true, config.webhooks[0].address])
})

test("notifications are off until asked for", () => {
  const all = ["notifications", "notifySoon", "notifyStart", "notifyGoals", "notifyAgainst", "notifyOvertime",
    "notifyFinal"]
  const kinds = Object.values(Settings.NOTIFY).filter(key => !all.includes(key))
  assert.ok(read({}, ...kinds).every(on => on === false), "the rest are to be picked")
  assert.deepEqual(read({ notifyFight: true, notifyOff: "yes" }, "notifyFight", "notifyOff"), [true, false])
  assert.deepEqual(read({}, ...all), [false, 15, true, true, false, true, true])
  assert.deepEqual(read({ notifications: "yes", notifySoon: 60, notifyAgainst: true, notifyFinal: false }, ...all),
    [false, 60, true, true, true, true, false])
})

test("the lines of a notification have each part once, wherever it's moved", () => {
  const lines = raw => read(raw, "noteTop", "noteBottom"), { placeNote } = Settings
  assert.deepEqual(lines({}), [["matchup", "clock"], ["player", "message"]])
  assert.deepEqual(lines({ noteTop: ["score", "score", "<b>", 5], noteBottom: ["score", "message"] }),
    [["score"], ["message"]])
  assert.deepEqual(lines({ noteTop: ["clock"], noteBottom: [] }), [["clock"], []])
  assert.deepEqual(read({ noteIcon: "puck" }, "noteIcon").concat(read({ noteIcon: "<b>" }, "noteIcon")),
    ["puck", "logo"])

  const config = { noteTop: ["message"], noteBottom: ["player", "score", "clock"] }
  assert.deepEqual(placeNote(config, "score", "noteTop", 0),
    { noteTop: ["score", "message"], noteBottom: ["player", "clock"] })
  assert.deepEqual(placeNote(config, "player", "noteBottom", 3),
    { noteTop: ["message"], noteBottom: ["score", "clock", "player"] })
  assert.deepEqual(placeNote(config, "message", "", -1), { noteTop: [], noteBottom: ["player", "score", "clock"] })
})

test("a reset puts pages back, but keeps the teams", () => {
  const { fresh, differs, RESETS } = Settings, all = Object.keys(RESETS)
  const config = Settings.read({
    teams: ["CAR", "BOS"], favorites: ["BOS"], notifications: true, logos: "90s", notifyFight: true,
    hotkeys: { menu: "SUPER + F9" }, delay: 60, barFinal: 0, style: "topshelf"
  })
  for (const page of all) {
    const values = fresh([page], config)
    assert.ok(differs(values, config), page)
    assert.ok(!differs(values, { ...config, ...values }), page)
  }
  const after = Settings.read({ ...config, ...fresh(all, config) })
  assert.deepEqual(after, Settings.read({ teams: ["CAR", "BOS"], notifications: true }), "nothing is left out")
})

test("changing teams", () => {
  const config = (teams, favorites) => ({ teams, favorites })
  const { toggleTeam, toggleFavorite, moveUp } = Settings
  assert.deepEqual(toggleTeam(config([], []), "BOS"), config(["BOS"], ["BOS"]), "the first one is a favorite")
  assert.deepEqual(toggleTeam(config(["BOS"], ["BOS"]), "CAR"), config(["BOS", "CAR"], ["BOS"]))
  assert.deepEqual(toggleTeam(config(["BOS", "CAR"], ["BOS"]), "BOS"), config(["CAR"], []))
  assert.deepEqual(toggleFavorite(config(["BOS", "CAR"], ["BOS"]), "CAR"), config(["BOS", "CAR"], ["BOS", "CAR"]))
  assert.deepEqual(toggleFavorite(config(["BOS", "CAR"], ["BOS"]), "BOS"), config(["BOS", "CAR"], []))
  assert.deepEqual(moveUp(config(["BOS", "CAR"], ["BOS"]), "CAR"), config(["CAR", "BOS"], ["BOS"]))
  assert.deepEqual(moveUp(config(["BOS", "CAR"], []), "BOS"), config(["BOS", "CAR"], []), "already at the top")
})

test("a team can go its own way", () => {
  const { wear } = Settings, own = ownLogos => read({ ownLogos }, "ownLogos")[0]
  assert.deepEqual([own(null), own("CAR"), own({ CAR: "80s", BOS: "<b>", XYZ: "80s" })], [{}, {}, { CAR: "80s" }])
  const config = { logos: "80s", ownLogos: { BOS: "70s" } }
  assert.deepEqual(wear(config, "CAR", "today"), { ownLogos: { BOS: "70s", CAR: "today" } })
  assert.deepEqual(wear(config, "BOS", "80s"), { ownLogos: {} }, "back with the rest")
  assert.deepEqual(config.ownLogos, { BOS: "70s" })
})

test("the panel's place, like the menu's, is on the screen, or none", () => {
  const at = value => read({ panelAt: value }, "panelAt")[0]
  assert.deepEqual([undefined, "left", { x: 0.5 }].map(at), [null, null, null])
  assert.deepEqual(at({ x: -3, y: 0.25 }), { x: 0, y: 0.25 })
})

test("games with a bell of their own", () => {
  const { games } = Settings.read({ games: { 2026020001: true, 2026020002: false, x: true, 2026020003: "yes" } })
  assert.deepEqual({ ...games }, { 2026020001: true, 2026020002: false })
  assert.deepEqual({ ...Settings.read({ games: "nope" }).games }, {})
})

test("whole divisions, and all the bells", () => {
  const car = { teams: ["CAR"], favorites: ["CAR"] }, both = Settings.toggleTeams(car, ["CAR", "NJD"])
  assert.deepEqual([[...both.teams], [...both.favorites]], [["CAR", "NJD"], ["CAR"]])
  assert.deepEqual([...Settings.toggleTeams(both, ["CAR", "NJD"]).teams], [])
  assert.deepEqual([...Settings.toggleBells(both).favorites], ["CAR", "NJD"])
  assert.deepEqual([...Settings.toggleBells({ teams: ["CAR"], favorites: ["CAR"] }).favorites], [])
  assert.deepEqual([...Settings.moveToTop({ teams: ["CAR", "BOS", "SEA"], favorites: [] }, "SEA").teams],
    ["SEA", "CAR", "BOS"])
})
