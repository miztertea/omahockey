// Turns what the NHL sends into the same from the made-up league: its teams,
// players, arenas, channels, headlines and, see numbers.js, numbers.
const { TEAMS, find, standIn } = require("./teams")
const names = require("./names")
const { learnRecords, move, moveSpring, sweater } = require("./numbers")

const CHANNELS = ["ICE 1", "ICE 2", "PUCKTV", "RINKSIDE", "BLUELINE+", "HOMEICE", "FROST", "NETCAM"]
const HALLS = ["Arena", "Center", "Garden", "Coliseum", "Fieldhouse", "Forum", "Ice House", "Pavilion"]
const SPONSORS = ["Granite", "Prairie", "Lantern", "Redwood", "Copper", "Summit", "Harbor", "Juniper", "Cinder"]
const NEWS = [
  "%1 find another gear in the third", "Five things we learned this week", "%1 power play is clicking at home",
  "Behind the mask: a day with the %1 goalies", "Rookies make their case for more ice time",
  "%1 close out the month on a high", "The best saves of the first half", "Practice notes: new lines, same pace",
  "%1 looking forward to a long homestand", "How the %1 built the league's best bench",
  "A look at the road ahead", "Fans' choice: goal of the month"
]
const TOWNS = ["Duluth", "Fargo", "Omaha", "Boise", "Reno", "Toledo", "Portland", "Buffalo Gap", "Bangor", "Eau Claire"]
const pick = (list, seed) => list[names.hash(seed) % list.length]
const arena = seed => `${pick(SPONSORS, seed)} ${pick(HALLS, seed + "!")}`
const arenaOf = real => arena("home of " + real)

const text = value => value?.default ?? value
const realTeam = o => TEAMS.find(team => team.real === text(o?.abbrev ?? o?.teamAbbrev ?? o?.triCode))

// A team's name, whole or in part, as it's called now.
function teamName(value, team) {
  const found = team ?? TEAMS.find(({ was }) => was.name === value || was.nicks.includes(value) || was.place === value)
  if (!found) return value
  const { was } = found
  return value === was.name ? found.name : was.nicks.includes(value) ? found.nick : found.place
}

const escaped = value => value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")
// Running text: whatever name of the real league is in it.
let words = null
const swaps = new Map()
function learn(people, standings) {
  learnRecords(standings)
  names.avoid(people.flatMap(({ first, last }) => [first + " " + last, last]))
  people.forEach(({ first, last }) => {
    const [given, family] = names.person(first, last)
    swaps.set(`${first} ${last}`, `${given} ${family}`).set(last, family)
  })
  TEAMS.forEach(({ name, abbrev, place, nick, real, was }) => {
    swaps.set(was.name, name).set(was.place, place).set(real, abbrev)
    was.nicks.forEach(old => swaps.set(old, nick).set(old.toUpperCase(), nick.toUpperCase()))
  })
  const longest = [...swaps.keys()].sort((a, b) => b.length - a.length).map(escaped)
  words = new RegExp(`(?<![\\p{L}\\d])(${longest.join("|")})(?![\\p{L}\\d])`, "gu")
}
const marks = value => value.replace(/Stanley Cup/g, "Cup").replace(/\bNHL(\.com)?\b/g, "League")
const prose = value => marks(value).replace(words, word => swaps.get(word))

// "<li>10 &ndash;&nbsp;Ron Francis (1981-91)</li>": numbers and years stay.
const PERSON = /\p{Lu}(?:&?[\p{L}.'’-]|;)+(?: \p{Lu}(?:[\p{L}.'’-]|&\w+;)+)+/gu
const listed = html => html.replace(/(<li>(?:\d+ ?(?:&ndash;|-)(?:&nbsp;| )*)?)([^<(:]+)/g,
  (all, start, who) => start + who.replace(PERSON, name => names.full(name)))

const byKey = {
  headline: (_, { seed, team, at = 0 }) =>
    NEWS[(names.hash(seed) + at) % NEWS.length].replace("%1", team?.nick ?? "Owls"),
  // The plugin reads the lines out of a preview. Any other story is the league's own words.
  summary: value => /projected lineup/i.test(value) ? prose(value) : "More on this after the next game.",
  title: prose, seriesTitle: prose, description: prose, longDescription: prose, text: prose, content: prose,
  network: value => pick(CHANNELS, value),
  venue: (value, { home }) => home ? arenaOf(home) : arena(value),
  venueLocation: (value, { home }) => TEAMS.find(({ real }) => real === home)?.place ?? value,
  headCoach: names.full, fullName: names.full, playerFullName: names.full,
  birthCity: value => pick(TOWNS, value), birthCountry: () => "USA",
  captainHistory: listed, coachingHistory: listed, generalManagerHistory: listed,
  retiredNumbersSummary: html => listed(html).replace(/(?<=<li>)\d+/g, number => sweater(Number(number))),
  trophy: prose
}
for (const key of ["commonName", "placeName", "placeNameWithPreposition", "teamCommonName", "teamFullName", "teamName",
  "teamPlaceName", "teamPlaceNameWithPreposition", "fullTeamName", "franchiseName", "opponentFranchiseName"]) {
  byKey[key] = (value, { team }) => teamName(value, /opponent/.test(key) ? null : team)
}
byKey.name = (value, { team }) => {
  if (/^\p{Lu}\.[ -]/u.test(value)) return names.full(value)
  return team ? teamName(value, team) : prose(value)
}

function walk(value, key, about) {
  if (Array.isArray(value)) return value.map((item, at) => walk(item, key, { ...about, at }))
  if (value && typeof value === "object") {
    const team = realTeam(value) ?? about.team
    const inside = { ...about, team, home: text(value.homeTeam?.abbrev) ?? about.home }
    const result = {}
    for (const name of Object.keys(value)) {
      // Other languages' spellings would give a name away.
      if (value.default !== undefined && name !== "default") continue
      result[name] = walk(value[name], name === "default" ? key : name, inside)
    }
    const given = text(value.firstName), family = text(value.lastName)
    if (typeof family === "string" && typeof (given ?? "") === "string") {
      const [first, last] = names.person(given ?? text(value.firstInitial) ?? family, family)
      const put = (field, name) => {
        if (value[field] !== undefined) result[field] = value[field]?.default === undefined ? name : { default: name }
      }
      put("firstName", first); put("firstInitial", first[0] + "."); put("lastName", last)
    }
    return result
  }
  if (typeof value !== "string" || !value) return value
  if (/abbrev|triCode/i.test(key) && TEAMS.some(({ real }) => real === value)) return standIn(value).abbrev
  return byKey[key]?.(value, about) ?? value
}

// Where a picture is says whose it is.
const addresses = body => body.replace(/(\/logos\/nhl\/svg\/|\/mugs\/nhl\/\d{8}\/)([A-Z]{3})(?=[_/])/g,
  (all, start, real) => start + (standIn(real)?.abbrev ?? real))

// recorded: the number of the game that's played goal by goal.
function rename(body, seed = "", recorded = 0) {
  return addresses(JSON.stringify(walk(move(JSON.parse(body), { recorded }), "", { seed })))
}

// The league's own address for one of ours: /roster/OMA/current.
function original(url) {
  const slugs = TEAMS.map(({ name, was }) => [name, was.name].map(whole => names.plain(whole).replace(/\W+/g, "-")))
  const real = url.replace(/(?<=\/)[A-Z]{3}(?=[/?]|$)/g, abbrev => find(abbrev)?.real ?? abbrev)
  return slugs.reduce((address, [ours, theirs]) => address.replace(ours, theirs), real)
}

// The old playoffs as they come with the plugin, see data/Springs.js.
function renameSprings({ teams, venues, names: rounds, springs }) {
  const who = entry => entry && [names.full(entry[0]), standIn(entry[1])?.abbrev ?? entry[1], ...entry.slice(2)]
  return {
    teams: teams.map(([real, , logo]) => {
      const { abbrev, nick, primary, accent } = standIn(real)
      return [abbrev, nick, logo.replace(/^.*\/[A-Z]+/, "nhl/" + abbrev), primary, accent]
    }),
    venues: venues.map(arena), names: rounds.map(prose),
    springs: springs.map(moveSpring).map(([year, titles, series, ...people]) =>
      [year, titles, series, ...people.map(who)])
  }
}

module.exports = { learn, rename, original, marks, prose, renameSprings }
