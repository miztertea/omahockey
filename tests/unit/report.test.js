const test = require("node:test"), assert = require("node:assert/strict")
const { execFileSync } = require("node:child_process"), fs = require("node:fs"), path = require("node:path")
const { root } = require("../load")

test("a bug report doesn't say where the webhooks go", () => {
  const [, filter] = /json -c --arg id \$id '([^']+)'/.exec(fs.readFileSync(path.join(root, "tools/report.sh"), "utf8"))
  const report = entry => JSON.parse(execFileSync("jq", ["-c", "--arg", "id", "x", filter],
    { input: JSON.stringify({ bar: { center: [{ id: "x", teams: ["CAR"], ...entry }] } }), encoding: "utf8" }))
  const webhooks = [{ id: "a", service: "telegram", on: true, token: "SECRET", chat: "SECRET" },
    { service: "slack", on: false, address: "https://x.test/SECRET" }, "SECRET"]
  assert.deepEqual(report({ webhooks }),
    { id: "x", teams: ["CAR"], webhooks: [{ service: "telegram", on: true }, { service: "slack", on: false }] })
  assert.deepEqual(report({ webhooks: "SECRET" }), { id: "x", teams: ["CAR"], webhooks: [] })
  assert.deepEqual(report({}), { id: "x", teams: ["CAR"] })
})
