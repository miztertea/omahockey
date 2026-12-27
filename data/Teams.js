.pragma library

// The 32 teams, with the league's number for each and their colors on a
// broadcast: primary fills the team's part of the scorebug, accent its shots and
// the flash of a goal.

const DIVISIONS = ["Atlantic", "Metropolitan", "Central", "Pacific"]

const TEAMS = [
  ["BOS", 6, "Boston Bruins", "Atlantic", "#FFB81C", "#FFB81C"],
  ["BUF", 7, "Buffalo Sabres", "Atlantic", "#003087", "#FFB81C"],
  ["DET", 17, "Detroit Red Wings", "Atlantic", "#CE1126", "#CE1126"],
  ["FLA", 13, "Florida Panthers", "Atlantic", "#041E42", "#C8102E"],
  ["MTL", 8, "Montréal Canadiens", "Atlantic", "#AF1E2D", "#192168"],
  ["OTT", 9, "Ottawa Senators", "Atlantic", "#C52032", "#C2912C"],
  ["TBL", 14, "Tampa Bay Lightning", "Atlantic", "#002868", "#002868"],
  ["TOR", 10, "Toronto Maple Leafs", "Atlantic", "#00205B", "#00205B"],
  ["CAR", 12, "Carolina Hurricanes", "Metropolitan", "#CE1126", "#CE1126"],
  ["CBJ", 29, "Columbus Blue Jackets", "Metropolitan", "#002654", "#CE1126"],
  ["NJD", 1, "New Jersey Devils", "Metropolitan", "#CE1126", "#CE1126"],
  ["NYI", 2, "New York Islanders", "Metropolitan", "#00539B", "#F47D30"],
  ["NYR", 3, "New York Rangers", "Metropolitan", "#0038A8", "#CE1126"],
  ["PHI", 4, "Philadelphia Flyers", "Metropolitan", "#F74902", "#F74902"],
  ["PIT", 5, "Pittsburgh Penguins", "Metropolitan", "#111111", "#FCB514"],
  ["WSH", 15, "Washington Capitals", "Metropolitan", "#041E42", "#C8102E"],
  ["CHI", 16, "Chicago Blackhawks", "Central", "#CF0A2C", "#CF0A2C"],
  ["COL", 21, "Colorado Avalanche", "Central", "#6F263D", "#236192"],
  ["DAL", 25, "Dallas Stars", "Central", "#006847", "#006847"],
  ["MIN", 30, "Minnesota Wild", "Central", "#154734", "#A6192E"],
  ["NSH", 18, "Nashville Predators", "Central", "#FFB81C", "#041E42"],
  ["STL", 19, "St. Louis Blues", "Central", "#002F87", "#FCB514"],
  ["UTA", 68, "Utah Mammoth", "Central", "#111111", "#6CACE4"],
  ["WPG", 52, "Winnipeg Jets", "Central", "#041E42", "#AC162C"],
  ["ANA", 24, "Anaheim Ducks", "Pacific", "#F47A38", "#B9975B"],
  ["CGY", 20, "Calgary Flames", "Pacific", "#C8102E", "#F1BE48"],
  ["EDM", 22, "Edmonton Oilers", "Pacific", "#041E42", "#FF4C00"],
  ["LAK", 26, "Los Angeles Kings", "Pacific", "#111111", "#A2AAAD"],
  ["SEA", 55, "Seattle Kraken", "Pacific", "#001628", "#68A2B9"],
  ["SJS", 28, "San Jose Sharks", "Pacific", "#006D75", "#EA7200"],
  ["VAN", 23, "Vancouver Canucks", "Pacific", "#00205B", "#00843D"],
  ["VGK", 54, "Vegas Golden Knights", "Pacific", "#B4975A", "#333F42"]
].map(([abbrev, id, name, division, primary, accent]) => ({ abbrev, id, name, division, primary, accent }))

// What a team with no entry gets: an all-star side, or a new franchise.
const UNKNOWN = { primary: "#3A3A3A", accent: "#5A5A5A" }

function find(abbrev) { return TEAMS.find(t => t.abbrev === abbrev) || null }
function colors(abbrev) { return find(abbrev) || UNKNOWN }

// Of a game's two teams, the side that's higher on a list; home if neither is.
function topSide({ away, home }, list) {
  const first = list.find(abbrev => abbrev === away.abbrev || abbrev === home.abbrev)
  return first === away.abbrev ? "away" : "home"
}

// "Red Wings", "Bruins", and what Carolina calls its own.
function nickname(abbrev) {
  const team = find(abbrev)
  if (!team) return abbrev
  if (abbrev === "CAR") return "Canes"
  const twoWords = /(Red Wings|Maple Leafs|Blue Jackets|Golden Knights)$/.exec(team.name)
  return twoWords ? twoWords[1] : team.name.split(" ").pop()
}

// The first of some colors that nobody would take for this other one, or the
// last: half the league wears navy or red.
function apart(colors, other) {
  const channels = color => (/^#([0-9a-f]{6})$/i.exec(String(color))?.[1] ?? "000000").match(/../g)
    .map(hex => parseInt(hex, 16) / 255)
  const theirs = channels(other)
  const distance = color => Math.hypot(...channels(color).map((n, i) => n - theirs[i]))
  return colors.find(color => distance(color) > 0.33) ?? colors[colors.length - 1]
}

// For a stripe along the team's own color: a second color, or white for the many
// with only the one.
function trim({ primary, accent }) { return apart([accent, "#FFFFFF"], primary) }

// Relative luminance, as WCAG has it: 0 for black, 1 for white.
function luminance(color) {
  const hex = /^#([0-9a-f]{6})$/i.exec(String(color))
  if (!hex) return 0
  const [r, g, b] = [0, 2, 4].map(at => {
    const channel = parseInt(hex[1].slice(at, at + 2), 16) / 255
    return channel <= 0.03928 ? channel / 12.92 : Math.pow((channel + 0.055) / 1.055, 2.4)
  })
  return 0.2126 * r + 0.7152 * g + 0.0722 * b
}

function textOn(color) { return luminance(color) > 0.4 ? "#111111" : "#FFFFFF" }

// How far apart two colors are, 1 to 21, as WCAG has it.
function contrast(a, b) {
  const [light, dark] = [luminance(a), luminance(b)].sort((x, y) => y - x)
  return (light + 0.05) / (dark + 0.05)
}

// Which of a team's colors marks things on this background, or the other one
// if they'd both be lost there.
function mark({ primary, accent }, background, other) {
  return [primary, accent].find(color => contrast(color, background) >= 3) ?? other
}

// Nearly black: needs an outline to show on the scorebug's own dark.
function isDark(color) { return luminance(color) < 0.03 }
