.pragma library
.import "../data/Clean.js" as Clean
.import "../data/Teams.js" as Teams

// The settings, as kept in the widget's entry in shell.json. That's a file
// people edit, so each is checked and has a default.

// The scorebug designs, in the order they're offered: a setting, and its file
// in scorebug/designs.
const DESIGNS = {
  barnburner: "BarnBurner", topshelf: "TopShelf", faceoff: "FaceOff",
  freshsheet: "FreshSheet", fivehole: "FiveHole", bardown: "BarDown"
}
const SIZES = { small: 0.85, medium: 1, large: 1.25 }

const within = (value, low, high) => Math.max(low, Math.min(high, value))
const oneOf = (value, allowed, fallback) => allowed.includes(value) ? value : fallback

function read(raw) {
  const s = raw && typeof raw === "object" ? raw : {}
  const teams = cleanTeams(s.teams)
  const favorites = s.favorites === undefined || s.favorites === null ? teams.slice(0, 1) : cleanTeams(s.favorites)
  return {
    // Followed teams, the highest priority first, and which of them may pop up.
    teams, favorites: favorites.filter(abbrev => teams.includes(abbrev)),
    autoRefresh: s.autoRefresh !== false,

    showAtPuckDrop: s.showAtPuckDrop !== false,
    showGoals: s.showGoals !== false,
    celebrateWins: s.celebrateWins !== false,

    // Desktop notifications: all of them, then each kind.
    notifications: s.notifications === true,
    notifySoon: s.notifySoon !== false,
    notifyStart: s.notifyStart !== false,
    notifyGoals: s.notifyGoals !== false,
    notifyAgainst: s.notifyAgainst === true,
    notifyFinal: s.notifyFinal !== false,

    barText: oneOf(s.barText, ["always", "live", "never"], "always"),
    style: oneOf(s.style, Object.keys(DESIGNS), "barnburner"),
    size: oneOf(s.size, Object.keys(SIZES).concat("custom"), "medium"),
    scale: cleanScale(s.scale),
    edge: oneOf(s.edge, ["top", "bottom"], "top"),
    x: cleanX(s.x),
    // A screen's name, or "" for whichever has the focus.
    monitor: Clean.matching(s.monitor, /^[A-Za-z0-9._-]{1,40}$/)
  }
}

// A list, or "CAR, BOS" as typed after `omarchy bar set`.
function cleanTeams(value) {
  const list = typeof value === "string" ? value.split(/[\s,]+/) : value
  return Clean.list(list, 100).map(Clean.abbrev)
    .filter((abbrev, i, all) => Teams.find(abbrev) && all.indexOf(abbrev) === i)
}

// How big "custom" is, next to medium.
function cleanScale(value) {
  const n = Number(value)
  return n > 0 && isFinite(n) ? Math.round(within(n, 0.5, 3) * 100) / 100 : 1
}

// How far from the middle of the screen, -1 for all the way left to 1 for
// right, so it's the same place on any screen.
function cleanX(value) {
  const n = Number(value)
  return isFinite(n) ? Math.round(within(n, -1, 1) * 1000) / 1000 : 0
}

function sizeFactor(config) { return SIZES[config.size] || config.scale }

// ---- Changes to the teams, as the settings to save -------------------------

function toggleTeam({ teams, favorites }, abbrev) {
  if (teams.includes(abbrev)) {
    const others = list => list.filter(a => a !== abbrev)
    return { teams: others(teams), favorites: others(favorites) }
  }
  // The first one picked is a favorite from the start.
  return { teams: teams.concat(abbrev), favorites: teams.length ? favorites : [abbrev] }
}

function toggleFavorite({ teams, favorites }, abbrev) {
  return { teams, favorites: teams.filter(a => favorites.includes(a) !== (a === abbrev)) }
}

function moveUp({ teams, favorites }, abbrev) {
  const order = teams.slice(), i = order.indexOf(abbrev)
  if (i > 0) order.splice(i - 1, 2, order[i], order[i - 1])
  return { teams: order, favorites }
}
