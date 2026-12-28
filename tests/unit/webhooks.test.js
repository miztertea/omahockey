const test = require("node:test"), assert = require("node:assert/strict")
const { execFileSync } = require("node:child_process")
const { load } = require("../load")
const Webhooks = load("lib/Webhooks.js"), Settings = load("lib/Settings.js"), Demo = load("lib/Demo.js")

const note = { title: "Maple Leafs @ Canes", body: "Canes <goal> & more!", team: "CAR",
  player: "Aho" }
const event = Webhooks.describe("goal", Demo.sample(["CAR", "TOR"]), note, "#CC0000", false)
const text = note.body, escaped = "Canes &lt;goal&gt; &amp; more!"

test("everything there is to know about it, flat", () => {
  assert.deepEqual(event, {
    source: "omahockey", event: "goal", test: false, title: note.title, message: text,
    game_id: "2099020001", state: "LIVE", period: 2, period_type: "REG", clock: "8:46",
    away: "TOR", home: "CAR", away_name: "Maple Leafs", home_name: event.home_name, away_score: 1, home_score: 4,
    team: "CAR", team_name: event.home_name, player: "Aho", color: "#CC0000", rgb: [204, 0, 0]
  })
  const planned = { id: "2026020700", away: "BOS", home: "CAR", awayScore: 0, homeScore: 0, state: "FUT" }
  const soon = Webhooks.describe("soon", planned, { ...note, body: "" }, "red", true)
  assert.deepEqual([soon.away, soon.home_score, soon.period, soon.clock, soon.test], ["BOS", 0, 0, "", true])
  assert.deepEqual([soon.title, soon.message, soon.color], ["OmaHockey", note.title, "#3A3A3A"], "one line only")
})

test("each service gets it its own way", () => {
  const ask = (service, hook) => Webhooks.request({ service, ...hook }, event), address = "https://x.test/a"
  assert.deepEqual(ask("discord", { address }), { url: address, headers: [], body: {
    embeds: [{ title: note.title, description: text, color: 0xCC0000 }], allowed_mentions: { parse: [] } } })
  assert.deepEqual(ask("homeAssistant", { address }), { url: address, headers: [], body: event })
  assert.deepEqual(ask("json", { address }), { url: address, headers: [], body: event })
  const topic = { url: "https://ntfy.sh", headers: [],
    body: { topic: "canes", title: note.title, message: text, priority: 4 } }
  assert.deepEqual(ask("ntfy", { address: "https://ntfy.sh/canes", token: "" }), topic)
  assert.deepEqual(ask("ntfy", { address: "https://ntfy.sh/canes/", token: "tk_1" }),
    { ...topic, headers: ["Authorization: Bearer tk_1"] })
  assert.deepEqual(ask("telegram", { token: "12:Ab", chat: "-100" }), {
    url: "https://api.telegram.org/bot12:Ab/sendMessage", headers: [],
    body: { chat_id: "-100", text: `<b>${note.title}</b>\n${escaped}`, parse_mode: "HTML" } })
  assert.deepEqual(ask("gotify", { address: "https://x.test/", token: "A1" }), { url: "https://x.test/message",
    headers: ["X-Gotify-Key: A1"], body: { title: note.title, message: text, priority: 8 } })
  assert.deepEqual(ask("slack", { address }).body.attachments, [{
    fallback: note.title + ": " + escaped, color: "#CC0000", title: note.title, text: escaped }])
})

test("only what can be right is kept", () => {
  const read = webhooks => Settings.read({ webhooks }).webhooks, one = raw => read([raw])[0]
  for (const junk of [null, "x", {}, [null, 5, "x"], [{ service: "constructor" }]]) assert.deepEqual(read(junk), [])
  for (const address of ["ftp://x", "x.test", "https://a b", 'https://a"b', "https://a\nheader = x", 7, null]) {
    assert.equal(one({ service: "json", address }).address, "", String(address))
  }
  assert.equal(one({ service: "json", address: " http://[::1]:8123/a?b=c " }).address, "http://[::1]:8123/a?b=c")
  assert.equal(one({ service: "ntfy", address: "https://ntfy.sh" }).address, "", "no topic")
  assert.equal(one({ service: "gotify", token: "a\nb" }).token, "")
  const first = one({ service: "discord", notifyGoals: false, noteTop: ["clock"], id: "<b>" })
  assert.deepEqual([first.id, first.on, first.notifyGoals, first.notifyFinal, first.notifySoon],
    ["hook0", false, false, true, 15])
  assert.deepEqual([first.noteTop, first.noteBottom], [["clock"], ["player", "score"]], "each part once")
})

test("each hears what it wants to", () => {
  const address = "https://x.test/a"
  const config = Settings.read({ notifications: true, notifyGoals: false, webhooks: [
    { id: "chat", service: "discord", on: true, address },
    { id: "lights", service: "homeAssistant", on: true, address, notifyFinal: false },
    { id: "off", service: "json", address }, { id: "unready", service: "gotify", on: true, address }
  ] })
  const told = (kind, isOver) => Settings.listeners(config).filter(one => Settings.wants(one, kind, isOver))
    .map(({ id }) => id ?? "desktop")
  assert.deepEqual(told("goal", false), ["chat", "lights"])
  assert.deepEqual(told("goal", true), ["lights"], "the winner isn't lost on who only wants goals")
  assert.deepEqual(told("final", true), ["desktop", "chat"])
  assert.deepEqual(told("fight", false), [])
  assert.deepEqual(Settings.listeners(Settings.read({})), [])
})

test("webhooks come, change and go", () => {
  let config = Settings.read(Settings.addHook(Settings.addHook(Settings.read({}), "a"), "b"))
  assert.deepEqual(config.webhooks.map(({ id, service, on }) => [id, service, on]),
    [["a", "discord", false], ["b", "discord", false]])
  config = Settings.read(Settings.changeHook(config, "b", { service: "telegram", chat: "@canes", notifySoon: 0 }))
  assert.deepEqual([config.webhooks[1].chat, config.webhooks[1].notifySoon, config.webhooks[0].notifySoon],
    ["@canes", 0, 15])
  assert.deepEqual(Settings.removeHook(config, "a").webhooks.map(({ id }) => id), ["b"])
})

test("curl reads the config as it was meant", () => {
  const body = { text: 'a "quote", a \\ and\na line é' }
  const config = Webhooks.curlConfig({ url: "file:///dev/null", headers: ["X-One: 1"], body })
  assert.equal(config.trim().split("\n").length, 4, "one line each, so nothing in it adds an option")
  const code = execFileSync("curl", ["-q", "--config", "-", "--libcurl", "-", "-s", "-o", "/dev/null"],
    { input: config, encoding: "utf8" })
  assert.ok(code.includes("X-One: 1"))
})

test("each has an id of its own, and there's a limit", () => {
  const read = webhooks => Settings.read({ webhooks }).webhooks
  const copied = read([{ id: "a", service: "ntfy" }, { id: "a", service: "slack" }, { service: "json" },
    { id: "hook0", service: "json" }])
  assert.equal(new Set(copied.map(({ id }) => id)).size, 4)
  assert.equal(copied[0].id, "a")
  assert.deepEqual(read(copied), copied, "and keeps it")
  assert.equal(read(Array(50).fill({ service: "json" })).length, Settings.MAX_HOOKS)
})
