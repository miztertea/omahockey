.pragma library
.import "Clean.js" as Clean

// The league publishes a new copy of its live feeds every so often, 20 seconds
// when this was written, and says in the headers how old the one you got is.
// curl adds those on a last line of their own.
const HEADERS = "\\n%header{age}|%header{cache-control}|%header{etag}"

// { body, age, left, tag }: age in seconds, left until the next copy is due or
// -1 if it doesn't say, and tag to tell one copy from another.
function parse(output) {
  const text = String(output || ""), end = text.lastIndexOf("\n")
  const headers = text.slice(end + 1).split("|")
  if (end < 0 || headers.length !== 3) return { body: text, age: 0, left: -1, tag: "" }
  const age = Clean.integer(headers[0], 60)
  const fresh = /s-maxage=(\d{1,6})/.exec(headers[1]) || /max-age=(\d{1,6})/.exec(headers[1])
  return {
    body: text.slice(0, end), age, tag: headers[2].slice(0, 200),
    left: fresh ? Math.max(0, Math.min(60, Number(fresh[1]) - age)) : -1
  }
}
