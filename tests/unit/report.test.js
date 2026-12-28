const test = require("node:test"), assert = require("node:assert/strict")
const { execFileSync } = require("node:child_process"), fs = require("node:fs"), os = require("node:os")
const path = require("node:path"), { root } = require("../load")

test("a bug report doesn't say where the webhooks go", t => {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), "omahockey-report-"))
  t.after(() => fs.rmSync(home, { recursive: true, force: true }))
  // In place of all that reaches the clipboard, the desktop, the logs or the league.
  const stubs = ["omarchy-shell", "omarchy-version", "omarchy-version-channel", "omarchy-theme-current",
    "omarchy-font-current", "hyprctl", "qs", "journalctl", "coredumpctl", "curl"]
  fs.mkdirSync(path.join(home, "bin"))
  for (const name of stubs) fs.writeFileSync(path.join(home, "bin", name), "#!/bin/sh\n", { mode: 0o755 })
  fs.writeFileSync(path.join(home, "bin/wl-copy"), '#!/bin/sh\ncat > "$HOME/copied"\n', { mode: 0o755 })

  const entry = more => ({ id: "miztertea.omahockey", teams: ["CAR"], ...more })
  const webhooks = [{ id: "a", service: "telegram", on: true, token: "SECRET", chat: "SECRET" },
    { service: "slack", on: false, address: "https://x.test/SECRET" }, "SECRET"]
  fs.mkdirSync(path.join(home, ".config/omarchy"), { recursive: true })
  fs.writeFileSync(path.join(home, ".config/omarchy/shell.json"),
    JSON.stringify({ bar: { center: [entry({ webhooks }), entry({ webhooks: "SECRET" }), entry()] } }))

  const shown = execFileSync("sh", [path.join(root, "tools/report.sh")], { encoding: "utf8", stdio: "pipe",
    env: { ...process.env, HOME: home, PATH: path.join(home, "bin") + path.delimiter + process.env.PATH } })
  assert.doesNotMatch(shown, /SECRET/)
  assert.equal(fs.readFileSync(path.join(home, "copied"), "utf8"), shown)
  const settings = shown.split("== Settings ==\n")[1].split("\n\n")[0].split("\n").map(line => JSON.parse(line))
  const { id, teams } = entry()
  assert.deepEqual(settings, [
    { id, teams, webhooks: [{ service: "telegram", on: true }, { service: "slack", on: false }] },
    { id, teams, webhooks: [] }, { id, teams }])
})
