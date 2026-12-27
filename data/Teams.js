.pragma library

// The 32 teams, and their colors on a broadcast: primary fills the team's part
// of the scorebug, accent its shots and the flash of a goal.

const DIVISIONS = ["Atlantic", "Metropolitan", "Central", "Pacific"]

const TEAMS = [
  ["BOS", "Boston Bruins", "Atlantic", "#FFB81C", "#FFB81C"],
  ["BUF", "Buffalo Sabres", "Atlantic", "#003087", "#FFB81C"],
  ["DET", "Detroit Red Wings", "Atlantic", "#CE1126", "#CE1126"],
  ["FLA", "Florida Panthers", "Atlantic", "#041E42", "#C8102E"],
  ["MTL", "Montréal Canadiens", "Atlantic", "#AF1E2D", "#192168"],
  ["OTT", "Ottawa Senators", "Atlantic", "#C52032", "#C2912C"],
  ["TBL", "Tampa Bay Lightning", "Atlantic", "#002868", "#002868"],
  ["TOR", "Toronto Maple Leafs", "Atlantic", "#00205B", "#00205B"],
  ["CAR", "Carolina Hurricanes", "Metropolitan", "#CE1126", "#CE1126"],
  ["CBJ", "Columbus Blue Jackets", "Metropolitan", "#002654", "#CE1126"],
  ["NJD", "New Jersey Devils", "Metropolitan", "#CE1126", "#CE1126"],
  ["NYI", "New York Islanders", "Metropolitan", "#00539B", "#F47D30"],
  ["NYR", "New York Rangers", "Metropolitan", "#0038A8", "#CE1126"],
  ["PHI", "Philadelphia Flyers", "Metropolitan", "#F74902", "#F74902"],
  ["PIT", "Pittsburgh Penguins", "Metropolitan", "#111111", "#FCB514"],
  ["WSH", "Washington Capitals", "Metropolitan", "#041E42", "#C8102E"],
  ["CHI", "Chicago Blackhawks", "Central", "#CF0A2C", "#CF0A2C"],
  ["COL", "Colorado Avalanche", "Central", "#6F263D", "#236192"],
  ["DAL", "Dallas Stars", "Central", "#006847", "#006847"],
  ["MIN", "Minnesota Wild", "Central", "#154734", "#A6192E"],
  ["NSH", "Nashville Predators", "Central", "#FFB81C", "#041E42"],
  ["STL", "St. Louis Blues", "Central", "#002F87", "#FCB514"],
  ["UTA", "Utah Mammoth", "Central", "#111111", "#6CACE4"],
  ["WPG", "Winnipeg Jets", "Central", "#041E42", "#AC162C"],
  ["ANA", "Anaheim Ducks", "Pacific", "#F47A38", "#B9975B"],
  ["CGY", "Calgary Flames", "Pacific", "#C8102E", "#F1BE48"],
  ["EDM", "Edmonton Oilers", "Pacific", "#041E42", "#FF4C00"],
  ["LAK", "Los Angeles Kings", "Pacific", "#111111", "#A2AAAD"],
  ["SEA", "Seattle Kraken", "Pacific", "#001628", "#68A2B9"],
  ["SJS", "San Jose Sharks", "Pacific", "#006D75", "#EA7200"],
  ["VAN", "Vancouver Canucks", "Pacific", "#00205B", "#00843D"],
  ["VGK", "Vegas Golden Knights", "Pacific", "#B4975A", "#333F42"]
].map(([abbrev, name, division, primary, accent]) => ({ abbrev, name, division, primary, accent }))

// What a team with no entry gets: an all-star side, or a new franchise.
const UNKNOWN = { primary: "#3A3A3A", accent: "#5A5A5A" }

function find(abbrev) { return TEAMS.find(t => t.abbrev === abbrev) || null }
function colors(abbrev) { return find(abbrev) || UNKNOWN }

// "Red Wings", "Bruins", and what Carolina calls its own.
// Of a game's two teams, the side that's higher on a list; home if neither is.
function topSide({ away, home }, list) {
  const first = list.find(abbrev => abbrev === away.abbrev || abbrev === home.abbrev)
  return first === away.abbrev ? "away" : "home"
}

function nickname(abbrev) {
  const team = find(abbrev)
  if (!team) return abbrev
  if (abbrev === "CAR") return "Canes"
  const twoWords = /(Red Wings|Maple Leafs|Blue Jackets|Golden Knights)$/.exec(team.name)
  return twoWords ? twoWords[1] : team.name.split(" ").pop()
}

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

// Nearly black: needs an outline to show on the scorebug's own dark.
function isDark(color) { return luminance(color) < 0.03 }
