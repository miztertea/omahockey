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

test("each webhook gets it once, and what it answers is known", { timeout: 20000 }, async () => {
  const heard = [], said = [], running = []
  const server = http.createServer((request, response) => {
    let body = ""
    request.on("data", chunk => { body += chunk })
    request.on("end", () => {
      heard.push({ url: request.url, token: request.headers["x-gotify-key"], type: request.headers["content-type"],
        body: JSON.parse(body) })
      running.push(...commandLines().filter(line => /curl .*--config -/.test(line)))
      response.statusCode = { "/gone": 404, "/moved": 302, "/broken": 502,
        "/busy": heard.filter(({ url }) => url === "/busy").length < 2 ? 503 : 200 }[request.url] ?? 200
      response.setHeader("Location", "/elsewhere")
      response.end()
    })
  })
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve))
  const base = "http://127.0.0.1:" + server.address().port
  const hook = (id, service, address, more) => ({ id, service, on: true, address, ...more })
  const webhooks = [
    hook("home", "homeAssistant", base + "/secret"), hook("gone", "json", base + "/gone"),
    hook("push", "gotify", base, { token: "hidden" }), hook("moved", "slack", base + "/moved"),
    hook("broken", "json", base + "/broken"), hook("busy", "json", base + "/busy"),
    hook("nobody", "ntfy", "http://127.0.0.1:1/nobody"),
    hook("chat", "discord", base + "/chat", { noteTop: ["score"], noteBottom: [] })
  ]
  const shell = run(`
    Commons.Translations { id: strings; directory: "file://${require("../load").root}/i18n" }
    QtObject { id: league
      property var config: Settings.read({ teams: ["CAR", "TOR"], webhooks: ${JSON.stringify(webhooks)} })
      function kit() { return { logo: "", primary: "#CC0000" } }
    }
    Notifier { id: words; strings: strings; config: league.config; kitFor: league.kit; isFavorite: () => true }
    Webhooks { id: hooks; config: league.config; words: words; kitFor: league.kit }
    Timer { interval: 300; running: true; onTriggered: {
      const all = league.config.webhooks
      all.slice(0, 7).forEach(hook => hooks.send(hook, ...words.sample("goal", ["CAR", "TOR"])))
      hooks.sendSample(all[7], "goal")
    } }
    Timer { interval: 100; repeat: true; running: true; onTriggered: {
      const codes = Object.values(hooks.answers)
      if (codes.length < 8 || codes.includes(-1)) return
      root.say("answers", hooks.answers)
      Qt.quit()
    } }`, { imports: ['"lib/Settings.js" as Settings'], onSaid: (name, value) => said.push(value) })
  assert.deepEqual(await shell.exited, [])
  server.close()

  assert.deepEqual(said, [{ home: 200, gone: 404, push: 200, moved: 302,
    broken: 502, busy: 200, chat: 200, nobody: 0 }])
  assert.deepEqual(heard.map(({ url }) => url).sort(), ["/broken", "/busy", "/busy", "/chat", "/gone",
    "/message", "/moved", "/secret"])
  const { type, body } = heard.find(({ url }) => url === "/secret")
  assert.deepEqual([type, body.event, body.test, body.home_score, body.rgb],
    ["application/json", "goal", false, 4, [204, 0, 0]])
  const [embed] = heard.find(({ url }) => url === "/chat").body.embeds
  assert.match(embed.description, /^TOR 1.4 CAR$/, "laid out its own way")
  assert.equal(heard.find(({ url }) => url === "/message").token, "hidden")
  assert.ok(running.length > 0)
  assert.deepEqual(running.filter(line => /secret|hidden|127\.0\.0\.1/.test(line)), [], "in no command line")
})
