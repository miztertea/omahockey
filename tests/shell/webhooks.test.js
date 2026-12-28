// The webhooks, against a server of our own.
const { test } = require("node:test"), assert = require("node:assert/strict")
const http = require("node:http"), fs = require("node:fs")
const { run } = require("../quickshell")

// Every command line there is right now.
function commandLines() {
  return fs.readdirSync("/proc").filter(name => /^\d+$/.test(name)).map(pid => {
    try { return fs.readFileSync(`/proc/${pid}/cmdline`, "utf8").replace(/\0/g, " ") } catch (e) { return "" }
  })
}

test("each service that's on hears of it once, and what it answers is known", { timeout: 20000 }, async () => {
  const heard = [], said = [], running = []
  const server = http.createServer((request, response) => {
    let body = ""
    request.on("data", chunk => { body += chunk })
    request.on("end", () => {
      heard.push({ url: request.url, token: request.headers["x-gotify-key"], type: request.headers["content-type"],
        body: JSON.parse(body) })
      running.push(...commandLines().filter(line => /curl .*--config -/.test(line)))
      response.statusCode = { "/gone": 404, "/moved": 302 }[request.url] ?? 200
      response.setHeader("Location", "/elsewhere")
      response.end()
    })
  })
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve))
  const base = "http://127.0.0.1:" + server.address().port
  const webhooks = {
    homeAssistant: { on: true, address: base + "/secret" }, json: { on: true, address: base + "/gone" },
    gotify: { on: true, address: base, token: "hidden" }, slack: { on: true, address: base + "/moved" },
    discord: { on: false, address: base + "/off" }, ntfy: { on: true, address: "http://127.0.0.1:1/nobody" }
  }
  const shell = run(`
    Commons.Translations { id: strings; directory: "file://${require("../load").root}/i18n" }
    QtObject { id: league
      property var config: Settings.read({ teams: ["CAR", "TOR"], webhooks: ${JSON.stringify(webhooks)} })
      function kit() { return { logo: "", primary: "#CC0000" } }
    }
    Notifier { id: words; strings: strings; config: league.config; kitFor: league.kit; isFavorite: () => true }
    Webhooks { id: hooks; config: league.config; words: words; kitFor: league.kit }
    Timer { interval: 300; running: true; onTriggered: {
      hooks.send(...words.sample("goal", ["CAR", "TOR"]))
      hooks.sendSample("discord", "fight")
      hooks.sendSample("telegram", "goal")
    } }
    Timer { interval: 100; repeat: true; running: true; onTriggered: {
      const codes = Object.values(hooks.answers)
      if (codes.length < 6 || codes.includes(-1)) return
      root.say("answers", hooks.answers)
      Qt.quit()
    } }`, { imports: ['"lib/Settings.js" as Settings'], onSaid: (name, value) => said.push(value) })
  assert.deepEqual(await shell.exited, [])
  server.close()

  assert.deepEqual(said, [{ homeAssistant: 200, json: 404, gotify: 200, slack: 302, discord: 200, ntfy: 0 }])
  assert.deepEqual(heard.map(({ url }) => url).sort(), ["/gone", "/message", "/moved", "/off", "/secret"])
  const { type, body } = heard.find(({ url }) => url === "/secret")
  assert.deepEqual([type, body.event, body.test, body.home_score, body.rgb],
    ["application/json", "goal", false, 4, [204, 0, 0]])
  assert.match(body.message, /TOR 1.4 CAR/, "the score too, though the lines leave it out")
  assert.equal(heard.find(({ url }) => url === "/message").token, "hidden")
  assert.ok(running.length > 0)
  assert.deepEqual(running.filter(line => /secret|hidden|127\.0\.0\.1/.test(line)), [], "in no command line")
})
