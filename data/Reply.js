.pragma library
.import "Clean.js" as Clean

// The league publishes a new copy of its live feeds every so often, on the 20
// seconds when this was written, and stamps each with when it runs out: that's
// its ETag, the first eight digits, in seconds since 1970. Nobody promised that,
// so it only counts if it makes sense. Failing that there's the copy's age, but
// from when the server nearby got it, which can be a while after.
// curl adds those on a last line of their own.
const HEADERS = "\\n%header{age}|%header{cache-control}|%header{etag}|%header{date}"

// { body, at, left, isStamped, tag }: at is when the copy was published, by our
// clock, left the seconds until the next one is due or -1 if it doesn't say,
// and tag tells one copy from another.
function parse(output, now) {
  const text = String(output || ""), end = text.lastIndexOf("\n")
  const headers = text.slice(end + 1).split("|"), second = Math.floor(now / 1000) * 1000
  if (end < 0 || headers.length !== 4) return { body: text, at: second, left: -1, isStamped: false, tag: "" }
  const body = text.slice(0, end), tag = headers[2].slice(0, 200)
  const age = Clean.integer(headers[0], 60)
  const fresh = /s-maxage=(\d{1,6})/.exec(headers[1]) || /max-age=(\d{1,6})/.exec(headers[1])
  const good = fresh ? Number(fresh[1]) : -1

  // It says 19 for the 20 it's up.
  const expires = parseInt(/^W\/"([0-9a-f]{8})\b/.exec(tag)?.[1], 16) * 1000 - skew(headers[3], now)
  const at = expires - (good + 1) * 1000
  if (good >= 0 && at <= now + 1000 && now - at < 60000) {
    return { body, at, left: Math.max(0, (expires - now) / 1000), isStamped: true, tag }
  }
  const left = fresh ? Math.max(0, Math.min(60, good - age)) : -1
  return { body, at: second - age * 1000, left, isStamped: false, tag }
}

// How far the league's clock is ahead of ours, in ms. It says so in whole
// seconds, and takes a moment to get here: up to 2 is no difference.
function skew(date, now) {
  const ahead = Date.parse(date) - Math.floor(now / 1000) * 1000
  return Math.abs(ahead) > 2000 ? ahead : 0
}
