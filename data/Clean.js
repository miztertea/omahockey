.pragma library

// Everything from the network or a file is untrusted. These turn a value into
// what it should be, or into something empty: never an error, and never
// anything longer or larger than the scorebug is ready for.

const MAX_BYTES = 3000000
// With a key like that, an object can't be made into a string or a number. A letter
// can also be there by its number.
const spelled = word => word.replace(/./g, c => `(${c}|\\\\u00${c.charCodeAt(0).toString(16)})`)
const SPOILT = new RegExp(`"(${spelled("toString")}|${spelled("valueOf")})"\\s*:`, "i")

function parseJson(text) {
  const raw = String(text || "")
  if (!raw || raw.length > MAX_BYTES || SPOILT.test(raw)) return null
  try {
    const value = JSON.parse(raw)
    return value && typeof value === "object" ? value : null
  } catch (e) {
    return null
  }
}

function list(value, max) {
  return Array.isArray(value) ? value.slice(0, max) : []
}

function matching(value, pattern, fallback = "") {
  const s = String(value ?? "")
  return pattern.test(s) ? s : fallback
}

function abbrev(value) {
  return matching(String(value || "").toUpperCase(), /^[A-Z]{2,3}$/)
}

function id(value) { return matching(value, /^\d{6,12}$/) }
function day(value) { return matching(value, /^\d{4}-\d{2}-\d{2}$/) }
// For a minute after the horn it's "OVER", until the league calls it final.
function gameState(value) {
  return matching(value === "OVER" ? "CRIT" : value, /^(FUT|PRE|LIVE|CRIT|FINAL|OFF|PPD|SUSP|CNCL)$/)
}
function periodType(value) { return matching(value, /^(REG|OT|SO)$/, "REG") }

// The channels a game is on, as [{ network, country }, ...]: the league's, or our
// own out of the cache.
function channels(value) {
  return list(value, 20).filter(Boolean)
    .map(tv => ({ network: text(tv.network, 12), country: text(tv.countryCode ?? tv.country, 2) }))
    .filter(tv => tv.network)
}

// A player's picture, from the league's own server.
function photo(value) { return matching(value, /^https:\/\/assets\.nhle\.com\/mugs\/[\w\/-]{1,80}\.png$/) }

// And that of a video or a story, for a tile.
function thumbnail(raw) {
  const pattern = /^https:\/\/media\.d3\.nhle\.com\/image\/private\/\{formatInstructions\}\/[\w\/-]{1,80}$/
  return matching(raw?.thumbnail?.templateUrl, pattern).replace("{formatInstructions}", "t_ratio16_9-size20")
}

// "7:05", as time elapsed in a period.
function periodTime(value) { return matching(value, /^\d{1,2}:\d{2}$/) }

function integer(value, max) {
  const n = Number(value)
  return isFinite(n) && n > 0 ? Math.min(Math.floor(n), max) : 0
}

// An ISO date as milliseconds, or 0.
function time(value) {
  const t = Date.parse(String(value || ""))
  return isFinite(t) ? t : 0
}

function text(value, max) {
  return String(value ?? "").replace(/[\x00-\x1f\x7f]/g, "").trim().slice(0, max)
}

// Names come as { default: "Aho", fi: ... }, or plain.
function name(value) {
  return text(value && typeof value === "object" ? value.default : value, 40)
}
