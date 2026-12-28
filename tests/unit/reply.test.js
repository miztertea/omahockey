const test = require("node:test"), assert = require("node:assert/strict")
const Reply = require("../load").load("data/Reply.js")

const mark = Date.parse("2026-12-28T01:17:20Z")
const stamp = ms => `W/"${(ms / 1000).toString(16)}--gzip"`
const parse = (headers, now) => Reply.parse("{}\n" + headers, now)

test("a stamped copy is from its mark, however old it says it is", () => {
  const reply = (age, now) => parse(`${age}|no-transform, max-age=19, s-maxage=19|${stamp(mark + 20000)}|`, now)
  assert.deepEqual(reply(7, mark + 9128),
    { body: "{}", at: mark, left: 10.872, isStamped: true, tag: stamp(mark + 20000) })
  assert.deepEqual([reply("", mark + 19500).at, reply(3, mark + 200).at], [mark, mark])
  const old = reply(19, mark + 21000)
  assert.deepEqual([old.at, old.left], [mark, 0], "one that has run out")
})

test("our clock can be wrong", () => {
  const reply = (now, date) => parse(`2|max-age=19|${stamp(mark + 20000)}|${new Date(date).toUTCString()}`, now)
  for (const off of [-45000, 7000, 3600000]) {
    const { at, left } = reply(mark + 3000 + off, mark + 3000)
    assert.deepEqual([at, left], [mark + off, 17], `${off} ms`)
  }
  assert.equal(reply(mark + 3900, mark + 2000).at, mark, "a slow reply isn't a wrong clock")
})

test("without a stamp that makes sense, by its age", () => {
  const now = mark + 9128
  assert.deepEqual(parse('7|no-transform, max-age=19, s-maxage=19|W/"6b"|', now),
    { body: "{}", at: mark + 2000, left: 12, isStamped: false, tag: 'W/"6b"' })
  for (const tag of ["", '"abc"', stamp(mark - 3600000), stamp(mark + 86400000), 'W/"deadbeefcafe"']) {
    const { at, left, isStamped } = parse(`7|max-age=19|${tag}|`, now)
    assert.deepEqual([at, left, isStamped], [mark + 2000, 12, false], tag)
  }
})

test("the time left is within a minute, or unknown", () => {
  const left = headers => parse(headers, mark).left
  assert.equal(left("30|max-age=19|x|"), 0)
  assert.equal(left("0|max-age=86400|x|"), 60)
  assert.equal(left("|||"), -1)
  assert.equal(left("<b>|no-store|x|x"), -1)
})

test("no headers, or nothing at all", () => {
  assert.deepEqual(Reply.parse("{}", mark + 300), { body: "{}", at: mark, left: -1, isStamped: false, tag: "" })
  assert.equal(Reply.parse(null, mark).body, "")
})
