.pragma library
.import "../data/Clean.js" as Clean
.import "../data/Teams.js" as Teams

// What the line in the bar is built of. There are two: barNext between games,
// and barLive during one. Each is a list of these, in order:
//   an icon, by its name in ICONS
//   "logo.BOS", that team's logo whoever is playing
//   "text.Go Canes", your own words
//   "our.logo", a side and what of it: see SIDES, and PARTS and SEASON
//   the ones in WORDS, and the MARKS that go between them
// BarLine.js has what they say. It's all from what's here anyway: none of them
// asks the league for anything.

const ICONS = {
  puck: "\u{F0879}", sticks: "\u{F087A}", skate: "\u{F0D35}", whistle: "\u{F09B6}", trophy: "\u{F0538}",
  siren: "\u{F078F}", fire: "\u{F0238}", bolt: "\u{F140B}", star: "\u{F04CE}", crown: "\u{F01A5}",
  calendar: "\u{F00ED}", clockFace: "\u{F0150}", screen: "\u{F0502}", stadium: "\u{F0FF9}"
}
const SIDES = ["our", "their", "away", "home"]
const PARTS = { barNext: ["logo", "abbrev", "name"], barLive: ["logo", "abbrev", "name", "score", "shots"] }
const SEASON = ["record", "place", "points", "streak", "lastTen", "goals"]
const WORDS = {
  barNext: ["at", "day", "date", "time", "countdown", "tv", "arena", "last"],
  barLive: ["at", "score", "period", "clock", "situation", "goal", "more", "tv", "arena"]
}
const MARKS = { dot: "·", bar: "|", dash: "–", slash: "/", bullet: "•", space: " " }
const MOST = 24, MOST_LETTERS = 24

// To start from.
const READY = {
  barNext: [
    ["our.logo", "at", "their.logo", "bar", "day", "time"],
    ["our.logo", "at", "their.abbrev", "dash", "day", "time"],
    ["puck", "countdown", "dot", "away.name", "at", "home.name"],
    ["our.logo", "our.record", "at", "their.logo", "their.record", "bar", "countdown"],
    ["our.logo", "last", "bar", "at", "their.logo", "day"],
    ["our.logo", "our.place", "bullet", "our.streak", "bullet", "at", "their.abbrev", "day"],
    ["away.logo", "at", "home.logo", "calendar", "day", "time", "screen", "tv"],
    ["puck", "away.abbrev", "at", "home.abbrev", "dot", "day", "time"]
  ],
  barLive: [
    ["our.logo", "our.score", "dash", "their.score", "their.logo", "bar", "period", "clock"],
    ["our.logo", "score", "at", "their.abbrev", "dash", "period", "clock"],
    ["puck", "away.name", "score", "home.name", "dot", "period", "clock"],
    ["away.logo", "away.score", "home.logo", "home.score", "bar", "period", "clock", "bar", "situation"],
    ["our.logo", "score", "their.logo", "siren", "goal"],
    ["our.logo", "score", "their.logo", "bar", "our.shots", "slash", "their.shots", "bar", "clock"],
    ["puck", "away.abbrev", "score", "home.abbrev", "dot", "period", "clock", "more"]
  ]
}

const has = (table, key) => Object.prototype.hasOwnProperty.call(table, key)

function isBrick(key, line) {
  if (typeof key !== "string") return false
  if (key.startsWith("text.")) return Clean.text(key.slice(5), MOST_LETTERS) === key.slice(5) && key.length > 5
  const [side, part] = key.split(".")
  if (side === "logo") return key === "logo." + part && !!Teams.find(part)
  if (part) return key === side + "." + part && SIDES.includes(side) && PARTS[line].concat(SEASON).includes(part)
  return has(ICONS, key) || has(MARKS, key) || WORDS[line].includes(key)
}

// The line as saved, or what the settings of 0.20 and before make of it.
function read(settings, line, teams) {
  const saved = settings[line]
  if (Array.isArray(saved)) return Clean.list(saved, MOST).filter(key => isBrick(key, line))
  return line === "barNext" ? oldNext(settings, teams) : oldLive(settings)
}
function oldIcon({ barIcon = "puck", barLogo }) {
  if (barIcon === "none") return []
  if (barIcon === "logo") return [Teams.find(Clean.abbrev(barLogo)) ? "logo." + barLogo : "our.logo"]
  return [has(ICONS, barIcon) ? barIcon : "puck"]
}
function withDot(first, second) {
  return first.length && second.length ? first.concat("dot", second) : first.concat(second)
}
function oldNext(settings, teams) {
  // With a single team, it goes without saying which one is playing next.
  const both = teams.length > 1 ? "both" : "opponent"
  const who = { both: ["away.abbrev", "at", "home.abbrev"], opponent: ["at", "their.abbrev"], off: [] }
  const when = { time: ["day", "time"], countdown: ["countdown"], off: [] }
  return oldIcon(settings).concat(withDot(
    has(who, settings.barNextTeams) ? who[settings.barNextTeams] : who[both],
    has(when, settings.barNextWhen) ? when[settings.barNextWhen] : when.time))
}
function oldLive(settings) {
  const { barLiveTeams, barScore, barClock, barMore } = settings, score = barScore === false ? [] : ["score"]
  const who = barLiveTeams === "off" ? score
    : barLiveTeams === "opponent" ? score.concat("at", "their.abbrev")
    : ["away.abbrev"].concat(score.length ? score : "at", "home.abbrev")
  return oldIcon(settings)
    .concat(withDot(who, barClock === false ? [] : ["period", "clock"]), barMore === false ? [] : "more")
}

// With one put in at this gap, counted before anything moves: 0 is in front of
// the first. from is where it was, or -1 for a new one, and gap -1 takes it out.
function put(line, key, from, gap) {
  const left = line.filter((_, i) => i !== from), to = from >= 0 && gap > from ? gap - 1 : gap
  return gap < 0 || left.length >= MOST ? left : left.slice(0, to).concat(key, left.slice(to))
}
