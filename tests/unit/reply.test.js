const test = require("node:test"), assert = require("node:assert/strict")
const Reply = require("../load").load("data/Reply.js")

test("the body, and what the headers say about it", () => {
  assert.deepEqual(Reply.parse('{"a":1}\n7|no-transform, max-age=19, s-maxage=19|W/"6b"'),
    { body: '{"a":1}', age: 7, left: 12, tag: 'W/"6b"' })
  assert.deepEqual(Reply.parse("{}\n|max-age=14|"), { body: "{}", age: 0, left: 14, tag: "" })
})

test("the time left is within a minute, or unknown", () => {
  const left = headers => Reply.parse("{}\n" + headers).left
  assert.equal(left("30|max-age=19|x"), 0)
  assert.equal(left("0|max-age=86400|x"), 60)
  assert.equal(left("||"), -1)
  assert.equal(left("<b>|no-store|x"), -1)
})

test("no headers, or nothing at all", () => {
  assert.deepEqual(Reply.parse("{}"), { body: "{}", age: 0, left: -1, tag: "" })
  assert.equal(Reply.parse(null).body, "")
})
