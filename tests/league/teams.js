// The made-up league our pictures show: a team in the place of each of the
// NHL's. [the one it stands in for, abbrev, place, nickname, colors as in
// data/Teams.js, its emblem in emblems.json].
const fs = require("node:fs"), path = require("node:path"), vm = require("node:vm")

const TEAMS = [
  ["BOS", "PRT", "Portland", "Lanterns", "#F2B632", "#1B2A41", "lighthouse"],
  ["BUF", "ALB", "Albany", "Meteors", "#22335C", "#F26B38", "meteor"],
  ["DET", "TOL", "Toledo", "Anvils", "#B3261E", "#B3261E", "anvil"],
  ["FLA", "MOB", "Mobile", "Turtles", "#1E6B52", "#E8B04A", "turtle"],
  ["MTL", "HFX", "Halifax", "Anchors", "#12355B", "#D64545", "anchor"],
  ["OTT", "KGN", "Kingston", "Rooks", "#2B2B33", "#C9A24B", "chess-rook"],
  ["TBL", "SAV", "Savannah", "Herons", "#1F5FA8", "#7FC4E8", "bird"],
  ["TOR", "HAM", "Hamilton", "Hammers", "#23407A", "#E0A030", "hammer"],
  ["CAR", "OMA", "Omaha", "Owls", "#0F5A40", "#E3A857", "owl"],
  ["CBJ", "LOU", "Louisville", "Bells", "#7A1F3D", "#D9B25F", "bell"],
  ["NJD", "TRN", "Trenton", "Sparks", "#C2410C", "#1F2937", "star"],
  ["NYI", "MTK", "Montauk", "Sails", "#0F6E8C", "#F08A4B", "sail-boat"],
  ["NYR", "HOB", "Hoboken", "Engines", "#1D3F8F", "#D13B3B", "train"],
  ["PHI", "SCR", "Scranton", "Embers", "#E4571B", "#1A1A1A", "fire"],
  ["PIT", "RNO", "Reno", "Rockets", "#4A2A82", "#FF8A1F", "rocket-launch"],
  ["WSH", "RIC", "Richmond", "Quills", "#1C2C4A", "#C9374A", "feather"],
  ["CHI", "MKE", "Milwaukee", "Barrels", "#8A4B1F", "#E9C46A", "barrel"],
  ["COL", "BLD", "Boulder", "Peaks", "#5B2B52", "#6FA8C9", "image-filter-hdr"],
  ["DAL", "ELP", "El Paso", "Cactus", "#2F7D32", "#D9E36B", "cactus"],
  ["MIN", "FAR", "Fargo", "Pines", "#1D4D3A", "#B5483A", "pine-tree"],
  ["NSH", "MEM", "Memphis", "Strings", "#E2A72E", "#2A2350", "guitar-acoustic"],
  ["STL", "KCC", "Kansas City", "Cogs", "#2A4B9B", "#F2C14E", "cog"],
  ["UTA", "BOI", "Boise", "Axes", "#1B1B1F", "#58B0C9", "axe"],
  ["WPG", "SKT", "Saskatoon", "Flakes", "#14406B", "#9AD0EC", "snowflake"],
  ["ANA", "SDG", "San Diego", "Boards", "#E9753A", "#1F8A8A", "surfing"],
  ["CGY", "BNF", "Banff", "Paws", "#A32638", "#EDB94C", "paw"],
  ["EDM", "YLK", "Yellowknife", "Moons", "#1B2559", "#F08C2E", "weather-night"],
  ["LAK", "BUR", "Burbank", "Reels", "#1A1A1A", "#B9BDC4", "movie-roll"],
  ["SEA", "TAC", "Tacoma", "Tides", "#0B3B4A", "#5FC2C2", "waves"],
  ["SJS", "SCZ", "Santa Cruz", "Bees", "#111111", "#F5C518", "bee"],
  ["VAN", "NAN", "Nanaimo", "Ferries", "#1A4480", "#3FA66B", "ferry"],
  ["VGK", "TUC", "Tucson", "Saucers", "#3A3F47", "#A6E05A", "ufo"]
].map(([real, abbrev, place, nick, primary, accent, emblem]) =>
  ({ real, abbrev, place, nick, primary, accent, emblem, name: `${place} ${nick}` }))

// Teams of long ago, for the old playoffs: any of the league's gets one of these.
const OLD = `Dayton Millers,Peoria Drovers,Erie Steamers,Tulsa Drillers,Macon Pilots,Butte Miners,Gary Welders,
  Salem Brigs,Akron Tires,Flint Torches,Waco Wagons,Utica Looms,Lowell Weavers,Bangor Loggers,Racine Wheels,
  Moline Plows,Joplin Picks,Laredo Spurs,Yuma Dunes,Provo Wasps,Eugene Runners,Juneau Sleds,Duluth Docks,
  Topeka Twisters,Lincoln Pennies,Camden Clocks,Newport Oars,Galena Lamps,Elmira Gliders,Muncie Jars,Dover Bricks,
  Ithaca Falls,Kenosha Keels,Bristol Bolts,Alton Rivers,Marion Mules,Beaumont Rigs,Monroe Kites,Medford Pears,Hilo Lava,
  Nome Huskies,Sitka Totems,Gander Wings,Truro Gales,Regina Wheat,Moncton Mills,Sudbury Nickels,Laval Lynx`
  .split(",").map(name => name.trim()).map(name => ({ name, place: name.split(" ")[0], nick: name.split(" ")[1] }))

// data/Teams.js knows the real ones by name.
const context = vm.createContext({})
const source = fs.readFileSync(path.join(__dirname, "../../data/Teams.js"), "utf8").replace(".pragma library", "")
vm.runInContext(source + "\nthis.real = TEAMS.map(t => ({ ...t, nick: nickname(t.abbrev) }))", context)
for (const team of TEAMS) {
  const { name, id, division, nick } = context.real.find(({ abbrev }) => abbrev === team.real)
  const own = /(Red Wings|Maple Leafs|Blue Jackets|Golden Knights|\S+)$/.exec(name)[1]
  Object.assign(team, { id, division, was: { name, place: name.slice(0, -own.length - 1), nicks: [own, nick] } })
}

const old = new Map()
const find = abbrev => TEAMS.find(team => team.abbrev === abbrev)
// The one for a team of the NHL's, of now or then.
function standIn(real) {
  const team = TEAMS.find(team => team.real === real)
  if (team || !/^[A-Z]{2,4}$/.test(real)) return team
  if (!old.has(real)) {
    const { name, place, nick } = OLD[old.size % OLD.length]
    const letters = place.slice(0, 3).toUpperCase()
    const abbrev = find(letters) ? place.slice(0, 2).toUpperCase() + nick[0] : letters
    old.set(real, { real, abbrev, name, place, nick, primary: "#3B3A4A", accent: "#D9C9A3", emblem: "shield" })
  }
  return old.get(real)
}

module.exports = { TEAMS, find, standIn }
