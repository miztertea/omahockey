const test = require("node:test"), assert = require("node:assert/strict")
const Videos = require("../load").load("data/Videos.js")

const video = (title, minute, duration, more) => ({
  title, contentDate: `2026-12-22T05:${minute}:00Z`, tags: [null, { slug: "gameid-2026020589" }],
  fields: { brightcoveId: "64100200" + minute + duration.length + title.length, duration }, ...more
})
const parse = (...items) => Videos.parse(JSON.stringify({ items }))
const titles = (...items) => parse(...items).map(({ title }) => title)

test("each once, by the better name", () => {
  assert.deepEqual(titles(
    video("CAR at VGK | Condensed Game", 59, "00:09:55"),
    video("CAR at VGK | Recap", 53, "00:04:57"), video("RECAP: Hurricanes at Golden Knights", 50, "00:05:01"),
    video("CAR@VGK: Stone rifles wrist shot past Bussi", 27, "00:00:44"),
    video("Barbashev sets up Stone", 27, "00:00:44"),
    video("CAR@VGK: Bussi with a great save", 25, "00:00:19"), video("CAR@VGK: Another save", 10, "00:00:19")
  ), ["CAR at VGK | Condensed Game", "CAR at VGK | Recap", "Barbashev sets up Stone", "Bussi with a great save",
    "Another save"])
})

test("only what can be played, with pictures only from the league", () => {
  const picture = templateUrl => ({ thumbnail: { templateUrl } })
  const good = "https://media.d3.nhle.com/image/private/{formatInstructions}/prd/abc"
  const videos = parse(null, {}, video("No number", 1, "", { fields: {} }), video("A", 10, "00:01:05", picture(good)),
    video("B", 30, "soon", picture("https://example.invalid/{formatInstructions}/t.png")))
  assert.deepEqual(videos.map(({ title, seconds, picture }) => [title, seconds, picture]), [
    ["A", 65, "https://media.d3.nhle.com/image/private/t_ratio16_9-size20/prd/abc"], ["B", 0, ""]
  ])
  assert.equal(Videos.parse("not json"), null)
})
