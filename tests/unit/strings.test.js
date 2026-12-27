const test = require("node:test"), assert = require("node:assert/strict")
const fs = require("node:fs"), path = require("node:path")
const { catalog, load, root } = require("../load")
const Settings = load("lib/Settings.js"), { ERAS } = load("data/Throwbacks.js")

const folders = ["", "data", "lib", "menu", "menu/controls", "menu/settings",
  "scorebug", "scorebug/designs", "scorebug/panel", "scorebug/parts"]
const sources = folders
  .flatMap(dir => fs.readdirSync(path.join(root, dir)).map(file => path.join(root, dir, file)))
  .filter(file => /\.(qml|js)$/.test(file))
const code = sources.map(file => fs.readFileSync(file, "utf8")).join("\n")

test("every string that's asked for is in the catalog", () => {
  for (const [, key] of code.matchAll(/\bt\("([\w.]+)"\)/g)) assert.ok(key in catalog, key)
})

test("every setting with a few answers has a name for each", () => {
  const { DESIGNS, SIZES, EDGES, SHOW, FINAL_HOLDS, FULLSCREEN, MINUTES_BEFORE, BAR_SECTIONS,
    CACHE_LIMITS, CACHE_DAYS } = Settings
  const groups = {
    design: Object.keys(DESIGNS), size: [...Object.keys(SIZES), "custom"], edge: EDGES, show: SHOW, showAbout: SHOW,
    finalHold: FINAL_HOLDS, fullscreen: FULLSCREEN, notifySoon: MINUTES_BEFORE, section: BAR_SECTIONS,
    sideSection: BAR_SECTIONS, logos: ERAS, cacheLimit: CACHE_LIMITS, cacheDays: CACHE_DAYS
  }
  for (const [group, values] of Object.entries(groups)) {
    for (const value of values) assert.ok(`${group}.${value}` in catalog, `${group}.${value}`)
  }
})

// Some keys are put together from a group and a name: "tab." + value. A
// setting's answers are in a group by its key.
test("every string in the catalog is used", () => {
  for (const key of Object.keys(catalog)) {
    const [group] = key.split(".")
    assert.ok([`"${key}"`, `"${group}."`, `key: "${group}"`].some(use => code.includes(use)), key)
  }
})
