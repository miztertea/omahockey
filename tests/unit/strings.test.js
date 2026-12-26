const test = require("node:test"), assert = require("node:assert/strict")
const fs = require("node:fs"), path = require("node:path")
const { catalog, root } = require("../load")

const folders = ["", "data", "lib", "menu", "menu/controls", "menu/settings",
  "scorebug", "scorebug/designs", "scorebug/parts"]
const sources = folders
  .flatMap(dir => fs.readdirSync(path.join(root, dir)).map(file => path.join(root, dir, file)))
  .filter(file => /\.(qml|js)$/.test(file))
const code = sources.map(file => fs.readFileSync(file, "utf8")).join("\n")

test("every string that's asked for is in the catalog", () => {
  for (const [, key] of code.matchAll(/\bt\("([\w.]+)"\)/g)) assert.ok(key in catalog, key)
})

// Some keys are put together from a group and a name: "tab." + value.
test("every string in the catalog is used", () => {
  for (const key of Object.keys(catalog)) {
    assert.ok(code.includes(`"${key}"`) || code.includes(`"${key.split(".")[0]}."`), key)
  }
})
