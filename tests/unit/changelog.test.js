const test = require("node:test"), assert = require("node:assert/strict")
const fs = require("node:fs"), path = require("node:path")
const { load, root } = require("../load")
const { parse } = load("lib/Changelog.js")

test("versions, what's under each, and no markup", () => {
  const text = "# Changelog\n\nWhat's new.\n\n## 1.1.0\n\n**New: a [page](https://x.test)**\n- One **thing**,\n"
    + "  on two lines\n- `Two`\n\n## 1.0.0\n\nThe first.\n"
  assert.deepEqual(parse(text), [
    { version: "1.1.0", groups: [{ title: "New: a page", items: ["One thing, on two lines", "Two"] }] },
    { version: "1.0.0", groups: [{ title: "", items: ["The first."] }] }
  ])
  assert.deepEqual([parse(""), parse(null), parse("nothing yet")], [[], [], []])
})

test("our own: the version in the manifest is first, and nothing is lost", () => {
  const read = file => fs.readFileSync(path.join(root, file), "utf8"), text = read("CHANGELOG.md")
  const versions = parse(text)
  assert.equal(versions[0].version, JSON.parse(read("manifest.json")).version)
  const items = [].concat(...versions.map(({ groups }) => [].concat(...groups.map(group => group.items))))
  assert.ok(items.length >= text.match(/^- /gm).length)
  assert.ok(items.every(item => item && !/\*\*|`|\]\(/.test(item)))
})
