const test = require("node:test"), assert = require("node:assert/strict")
const { execFileSync } = require("node:child_process")
const { load } = require("../load")
const Webhooks = load("lib/Webhooks.js"), Settings = load("lib/Settings.js"), Demo = load("lib/Demo.js")

const note = { title: "Maple Leafs @ Canes", body: "Canes <goal> & more!", score: "TOR 1–4 CAR", team: "CAR",
  player: "Aho" }
const event = Webhooks.describe("goal", Demo.sample(["CAR", "TOR"]), note, "#CC0000", false)
const text = note.body + "\n" + note.score, escaped = "Canes &lt;goal&gt; &amp; more!\n" + note.score

test("everything there is to know about it, flat", () => {
  assert.deepEqual(event, {
    source: "omahockey", event: "goal", test: false, title: note.title, message: text,
    game_id: "2099020001", state: "LIVE", period: 2, period_type: "REG", clock: "8:46",
    away: "TOR", home: "CAR", away_name: "Maple Leafs", home_name: event.home_name, away_score: 1, home_score: 4,
    team: "CAR", team_name: event.home_name, player: "Aho", color: "#CC0000", rgb: [204, 0, 0]
  })
  const planned = { id: "2026020700", away: "BOS", home: "CAR", awayScore: 0, homeScore: 0, state: "FUT" }
  const soon = Webhooks.describe("soon", planned, { ...note, body: "", score: "" }, "red", true)
  assert.deepEqual([soon.away, soon.home_score, soon.period, soon.clock, soon.test], ["BOS", 0, 0, "", true])
  assert.deepEqual([soon.title, soon.message, soon.color], ["OmaHockey", note.title, "#3A3A3A"], "one line only")
})

test("each service gets it its own way", () => {
  const ask = (service, hook) => Webhooks.request(service, hook, event), address = "https://x.test/a"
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

test("only what can be right is kept, and used", () => {
  const read = webhooks => Settings.read({ webhooks }).webhooks
  for (const junk of [null, "x", [], { nope: { on: true } }, { discord: "x" }]) assert.deepEqual(read(junk), {})
  for (const address of ["ftp://x", "x.test", "https://a b", 'https://a"b', "https://a\nheader = x", 7, null]) {
    assert.equal(read({ json: { on: true, address } }).json.address, "", String(address))
  }
  assert.equal(read({ json: { address: " http://[::1]:8123/a?b=c " } }).json.address, "http://[::1]:8123/a?b=c")
  assert.equal(read({ ntfy: { address: "https://ntfy.sh" } }).ntfy.address, "", "no topic")
  assert.equal(read({ gotify: { token: "a\nb" } }).gotify.token, "")

  const on = { ntfy: { on: true, address: "https://ntfy.sh/canes" }, gotify: { on: true, address: "https://x.test" },
    telegram: { on: true, token: "1:a", chat: "@canes" }, discord: { on: false, address: "https://x.test" } }
  assert.deepEqual(Webhooks.active(read(on)), ["ntfy", "telegram"], "gotify has no token")
  const tells = raw => Settings.tells(Settings.read(raw))
  assert.deepEqual([{}, { notifications: true }, { webhooks: on }].map(tells), [false, true, true])
  const { webhooks } = Webhooks.change(read(on), "ntfy", { on: false })
  assert.deepEqual([webhooks.ntfy, webhooks.telegram.on],
    [{ on: false, address: "https://ntfy.sh/canes", token: "" }, true])
})

test("curl reads the config as it was meant", () => {
  const body = { text: 'a "quote", a \\ and\na line é' }
  const config = Webhooks.curlConfig({ url: "file:///dev/null", headers: ["X-One: 1"], body })
  assert.equal(config.trim().split("\n").length, 4, "one line each, so nothing in it adds an option")
  const code = execFileSync("curl", ["-q", "--config", "-", "--libcurl", "-", "-s", "-o", "/dev/null"],
    { input: config, encoding: "utf8" })
  assert.ok(code.includes("X-One: 1"))
})
