.pragma library
.import "../data/Clean.js" as Clean
.import "../data/Teams.js" as Teams
.import "../data/Throwbacks.js" as Throwbacks
.import "Bricks.js" as Bricks
.import "Hotkeys.js" as Hotkeys
.import "Webhooks.js" as Webhooks

// The settings, as kept in the widget's entry in shell.json. That's a file
// people edit, so each is checked and has a default.

// The scorebug designs, in the order they're offered: a setting, and its file
// in scorebug/designs.
const DESIGNS = {
  barnburner: "BarnBurner", topshelf: "TopShelf", faceoff: "FaceOff",
  freshsheet: "FreshSheet", fivehole: "FiveHole", bardown: "BarDown"
}
const SIZES = { small: 0.85, medium: 1, large: 1.25 }

// The answers to the rest, in the order they're offered. On a slider the default is
// the one in the middle.
const EDGES = ["top", "bottom"]
// When the scorebug comes up by itself: for the whole game, for the moments that
// are picked, or never.
const SHOW = ["game", "moments", "asked"]
const MOMENTS = ["upStart", "upPeriod", "upPowerPlay", "upGoals", "upAgainst", "upMilestone", "upOvertime", "upWin",
  "upLoss"]
const PICKED_FIRST = ["upGoals", "upMilestone", "upOvertime", "upWin", "upLoss"]
// Up for the whole game, these bring it back once it's put away.
const BRING_BACK = ["upStart", "upGoals", "upMilestone", "upOvertime", "upWin"]
// Seconds it stays for a moment, and after the horn.
const UP_FOR = [6, 8, 10, 12, 20, 30, 60]
const FINAL_HOLDS = [30, 60, 90, 180, 300]
// What there can be a desktop notification for, and the setting for each.
const NOTIFY = {
  soon: "notifySoon", start: "notifyStart", period: "notifyPeriod", break: "notifyBreak", overtime: "notifyOvertime",
  shootout: "notifyShootout", goal: "notifyGoals", against: "notifyAgainst", hatTrick: "notifyHatTrick",
  milestone: "notifyMilestone", powerPlay: "notifyPowerPlay", kill: "notifyKill", pulled: "notifyPulled",
  fight: "notifyFight", off: "notifyOff", final: "notifyFinal"
}
const NOTIFIED_FIRST = ["notifyStart", "notifyGoals", "notifyOvertime", "notifyFinal"]
// What one is made of: its picture, which is no logo, that of the team it's about,
// your own team's or an icon, and the parts on its two lines.
const NOTE_LOGOS = ["none", "logo", "mine"]
const NOTE_ICONS = NOTE_LOGOS.concat(Object.keys(Bricks.ICONS))
const NOTE_PARTS = ["message", "player", "score", "clock", "matchup"]
const NOTE_LINES = { noteTop: ["matchup", "clock"], noteBottom: ["player", "message"] }
// Read later, and without the game beside it, so with the score.
const HOOK_LINES = { noteTop: ["message"], noteBottom: ["player", "score", "clock"] }
const FULLSCREEN = ["behind", "over"]  // off and on, as a switch
const MINUTES_BEFORE = [0, 5, 15, 30, 60]
const BAR_FINAL = [0, 15, 30, 60, 120]
// Seconds behind the league. It has news every 20: from STEADY on, the next is in
// before the last one's up, and the clock needn't guess.
const STEADY = 25, MAX_DELAY = 120
// Minutes between looks at what isn't live, and which it is to begin with.
const EVERY = {
  everyStats: [0.5, 1, 5], everyVideos: [2, 3, 5, 10, 30], everySchedule: [15, 30, 60],
  everyStandings: [180, 360, 720], everyPages: [30, 60, 180]
}
const EVERY_FIRST = { everyStats: 1, everyVideos: 5, everySchedule: 30, everyStandings: 360, everyPages: 60 }
const CACHE_LIMITS = [25, 50, 100, 250, 500]
const MAX_HOOKS = 20
const CACHE_DAYS = [7, 14, 30, 90, 0]
// The parts of Omarchy's bar, in order.
const BAR_SECTIONS = ["left", "centerBegin", "center", "centerEnd", "tray", "right"]

// The menu's pages.
const PAGE_ICONS = {
  schedule: "\u{F0879}", calendar: "\u{F0E17}", standings: "\u{F0D25}", playoffs: "\u{F0538}", radio: "\u{F02CB}",
  settings: "\u{F0493}",
  teams: "\u{F0849}", scorebug: "\u{F127E}", bar: "\u{F1513}", notifications: "\u{F009E}",
  general: "\u{F062E}", about: "\u{F02FD}"
}

const within = (value, low, high) => Math.max(low, Math.min(high, value))
const oneOf = (value, allowed, fallback) => allowed.includes(value) ? value : fallback
const numberIn = (value, allowed, fallback) => oneOf(Number(value ?? fallback), allowed, fallback)

function read(raw) {
  const s = raw && typeof raw === "object" ? raw : {}
  const teams = cleanTeams(s.teams)
  const favorites = cleanTeams(s.favorites ?? teams.slice(0, 1))
  const show = oneOf(s.show, SHOW, "game")
  const picked = MOMENTS.filter(key => typeof s[key] === "boolean" ? s[key] : PICKED_FIRST.includes(key))
  const every = {}, comesUp = {}
  MOMENTS.forEach(key => { comesUp[key] = picked.includes(key) })
  // One that's no longer offered becomes the next longer one: never more often
  // than was asked for.
  Object.keys(EVERY).forEach(key => {
    const asked = Number(s[key]), offered = EVERY[key]
    every[key] = asked > 0 ? offered.find(minutes => minutes >= asked) ?? offered[offered.length - 1] : EVERY_FIRST[key]
  })
  return Object.assign(every, comesUp, readNotices(s, NOTE_LINES), {
    // Followed teams, the highest priority first, and which of them may pop up.
    teams, favorites: favorites.filter(abbrev => teams.includes(abbrev)),
    // Games with a bell of their own, whatever their teams have: { id: on }.
    games: cleanGames(s.games),
    autoRefresh: s.autoRefresh !== false,
    delay: cleanDelay(s.delay),

    // On disk: how many MB at most, and the days a picture nobody looks at is
    // kept (0 for ever).
    cacheLimit: numberIn(s.cacheLimit, CACHE_LIMITS, 100),
    cacheDays: numberIn(s.cacheDays, CACHE_DAYS, 30),

    // Which moments it comes up for, as show has it. The picks are settings too.
    show,
    moments: { game: BRING_BACK, moments: picked, asked: [] }[show],
    upFor: numberIn(s.upFor, UP_FOR, 12),
    finalHold: numberIn(s.finalHold, FINAL_HOLDS, 90),
    fullscreen: oneOf(s.fullscreen, FULLSCREEN, "over"),

    // Desktop notifications: all of them. What for and the lines are above, and
    // each webhook has its own.
    notifications: s.notifications === true,
    webhooks: readHooks(s.webhooks),
    noteIcon: oneOf(s.noteIcon, NOTE_ICONS, "logo"),

    // In the bar, between games and during one: see Bricks.js.
    barNext: Bricks.read(s, "barNext", teams),
    barLive: Bricks.read(s, "barLive", teams),
    // Minutes a final score stays before the next game takes its place.
    barFinal: numberIn(s.barFinal, BAR_FINAL, 30),

    hotkeys: Hotkeys.read(s.hotkeys),

    style: oneOf(s.style, Object.keys(DESIGNS), "barnburner"),
    logos: oneOf(s.logos, Throwbacks.ERAS, "today"),
    ownLogos: cleanOwnLogos(s.ownLogos),
    size: oneOf(s.size, Object.keys(SIZES).concat("custom"), "medium"),
    scale: cleanScale(s.scale),
    edge: oneOf(s.edge, EDGES, "top"),
    x: cleanX(s.x),
    // The game panel's own place, once it's dragged off the scorebug, or null.
    panelAt: cleanSpot(s.panelAt),
    menuAt: cleanSpot(s.menuAt),        // and the menu's, off the bar
    // A screen's name, or "" for whichever has the focus.
    monitor: Clean.matching(s.monitor, /^[A-Za-z0-9._-]{1,40}$/)
  })
}

// What somebody is told, and on which lines: the desktop, or a webhook.
function readNotices(raw, lines) {
  const told = { notifySoon: numberIn(raw.notifySoon, MINUTES_BEFORE, 15) }, used = []
  Object.values(NOTIFY).filter(key => key !== "notifySoon").forEach(key => {
    told[key] = typeof raw[key] === "boolean" ? raw[key] : NOTIFIED_FIRST.includes(key)
  })
  Object.keys(lines).forEach(key => {
    // Each part once.
    told[key] = Clean.list(Array.isArray(raw[key]) ? raw[key] : lines[key], 20)
      .filter(part => NOTE_PARTS.includes(part) && !used.includes(part) && used.push(part))
  })
  return told
}
function readHook(raw, index) {
  const hook = Webhooks.read(raw, index)
  return hook && Object.assign(readNotices(raw, HOOK_LINES), hook)
}
// Each with an id of its own, also one that was copied.
function readHooks(list) {
  const used = []
  return Clean.list(list, MAX_HOOKS).map(readHook).filter(Boolean).map(hook => {
    for (let n = 0; used.includes(hook.id); n++) hook.id = "hook" + n
    used.push(hook.id)
    return hook
  })
}

// A list, or "CAR, BOS" as typed after `omarchy bar set`.
function cleanTeams(value) {
  const list = typeof value === "string" ? value.split(/[\s,]+/) : value
  return [...new Set(Clean.list(list, 100).map(Clean.abbrev).filter(Teams.find))]
}

function cleanGames(value) {
  const kept = {}
  Object.entries(value && typeof value === "object" ? value : {}).slice(0, 200)
    .filter(([id, on]) => Clean.id(id) && typeof on === "boolean").forEach(([id, on]) => { kept[id] = on })
  return kept
}

// Teams that wear another era than the rest: { CAR: "80s" }.
function cleanOwnLogos(value) {
  const own = value && typeof value === "object" ? value : {}
  const kept = {}
  Teams.TEAMS.forEach(({ abbrev }) => { if (Throwbacks.ERAS.includes(own[abbrev])) kept[abbrev] = own[abbrev] })
  return kept
}

function cleanDelay(value) {
  const n = Number(value ?? STEADY)
  return isFinite(n) ? Math.round(within(n, 0, MAX_DELAY)) : STEADY
}

// How big "custom" is, next to medium.
function cleanScale(value) {
  const n = Number(value)
  return n > 0 && isFinite(n) ? Math.round(within(n, 0.5, 3) * 100) / 100 : 1
}

// { x, y }, each a share of the screen from the top left.
function cleanSpot(value) {
  const { x, y } = value && typeof value === "object" ? value : {}
  if (![x, y].every(n => typeof n === "number" && isFinite(n))) return null
  return { x: within(x, 0, 1), y: within(y, 0, 1) }
}

// How far from the middle of the screen, -1 for all the way left to 1 for
// right, so it's the same place on any screen.
function cleanX(value) {
  const n = Number(value)
  return isFinite(n) ? Math.round(within(n, -1, 1) * 1000) / 1000 : 0
}

function sizeFactor(config) { return SIZES[config.size] || config.scale }

// ---- Back to how it came ---------------------------------------------------

// What a reset of each page is about. The teams stay, and so do the webhooks and
// whether there are notifications at all.
const RESETS = {
  teams: ["logos", "ownLogos", "favorites"],
  scorebug: ["style", "size", "scale", "x", "edge", "monitor", "fullscreen", "show", "upFor", "finalHold"]
    .concat(MOMENTS),
  bar: ["barNext", "barLive", "barFinal"],
  notifications: ["noteIcon"].concat(Object.values(NOTIFY), Object.keys(NOTE_LINES)),
  general: ["hotkeys", "autoRefresh", "delay", "cacheLimit", "cacheDays"].concat(Object.keys(EVERY))
}
const BAR_HOME = "center"              // as in the manifest

// What to save for these pages.
function fresh(pages, { teams }) {
  const first = read({ teams }), values = {}
  pages.forEach(page => RESETS[page].forEach(key => { values[key] = first[key] }))
  return values
}
function differs(values, config) {
  return Object.keys(values).some(key => JSON.stringify(values[key]) !== JSON.stringify(config[key]))
}

// ---- Who's told what -------------------------------------------------------

// The desktop, as the settings themselves, and the webhooks that are on.
function listeners(config) {
  const hooks = config.webhooks.filter(hook => hook.on && Webhooks.isReady(hook))
  return config.notifications ? [config].concat(hooks) : hooks
}
// The goal that ends it is only told to who doesn't hear that it's over.
function wants(listener, kind, isOver) {
  return listener[NOTIFY[kind]] && !(isOver && ["goal", "against"].includes(kind) && listener.notifyFinal)
}

// ---- Changes to those ------------------------------------------------------

function addHook({ webhooks }, id) { return { webhooks: webhooks.concat(readHook({ id, service: "discord" }, 0)) } }
// For another service it starts over: the address of the old one is no good to it.
function changeHook({ webhooks }, id, values) {
  return { webhooks: webhooks.map(hook => {
    if (hook.id !== id) return hook
    const isOther = values.service && values.service !== hook.service
    return Object.assign({}, hook, isOther && { on: false, address: "", token: "", chat: "" }, values)
  }) }
}
function removeHook({ webhooks }, id) { return { webhooks: webhooks.filter(hook => hook.id !== id) } }

// A part of the notifications moved to this gap in this line, or taken out
// without one: the settings to save.
function placeNote(config, part, line, gap) {
  const placed = {}
  Object.keys(NOTE_LINES).forEach(key => {
    placed[key] = Bricks.put(config[key], part, config[key].indexOf(part), key === line ? gap : -1)
  })
  return placed
}

// ---- Changes to the teams, as the settings to save -------------------------

function toggleTeam({ teams, favorites }, abbrev) {
  if (teams.includes(abbrev)) {
    const others = list => list.filter(a => a !== abbrev)
    return { teams: others(teams), favorites: others(favorites) }
  }
  // The first one picked is a favorite from the start.
  return { teams: teams.concat(abbrev), favorites: teams.length ? favorites : [abbrev] }
}

// All of these at once, or none if they all were.
function toggleTeams({ teams, favorites }, abbrevs) {
  const missing = abbrevs.filter(abbrev => !teams.includes(abbrev))
  const left = missing.length ? teams.concat(missing) : teams.filter(abbrev => !abbrevs.includes(abbrev))
  const bells = teams.length ? favorites : missing.slice(0, 1)
  return { teams: left, favorites: bells.filter(abbrev => left.includes(abbrev)) }
}

// Everybody's bell on, or off if they all were.
function toggleBells({ teams, favorites }) { return { favorites: favorites.length < teams.length ? teams : [] } }

// The one the rest wear is no exception.
function wear({ logos, ownLogos }, abbrev, era) {
  const others = Object.assign({}, ownLogos)
  delete others[abbrev]
  return { ownLogos: era === logos ? others : Object.assign(others, { [abbrev]: era }) }
}

function toggleFavorite({ teams, favorites }, abbrev) {
  return { teams, favorites: teams.filter(a => favorites.includes(a) !== (a === abbrev)) }
}

function moveUp({ teams, favorites }, abbrev) {
  const order = teams.slice(), i = order.indexOf(abbrev)
  if (i > 0) order.splice(i - 1, 2, order[i], order[i - 1])
  return { teams: order, favorites }
}
function moveToTop({ teams, favorites }, abbrev) {
  return { teams: [abbrev].concat(teams.filter(a => a !== abbrev)), favorites }
}
