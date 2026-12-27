.pragma library
.import "Clean.js" as Clean
.import "Lineups.js" as Lineups

// All about a team: { roster, tracked, news, retired }, from roster/<team>,
// club-stats/<team>, edge/team-detail/<id>, its stories, and the record book.

const PICTURE = /^https:\/\/media\.d3\.nhle\.com\/image\/private\/\{formatInstructions\}\/[\w\/-]{1,80}$/

function parse(roster, stats, edge, stories, franchise) {
  const players = Lineups.readRoster(roster)
  if (!players.length) return null
  return {
    roster: withNumbers(players, Clean.parseJson(stats)),
    tracked: tracked(Clean.parseJson(edge)),
    news: Clean.list(Clean.parseJson(stories)?.items, 12).map(story).filter(Boolean),
    retired: retired(Clean.parseJson(franchise)?.data?.[0]?.retiredNumbersSummary)
  }
}

// The roster with everyone's season so far, who has done the most first.
function withNumbers(players, stats) {
  const lines = {}
  Clean.list(stats?.skaters, 80).concat(Clean.list(stats?.goalies, 20)).forEach(raw => {
    lines[Clean.id(raw?.playerId)] = {
      games: Clean.integer(raw?.gamesPlayed, 99), goals: Clean.integer(raw?.goals, 99),
      assists: Clean.integer(raw?.assists, 199), wins: Clean.integer(raw?.wins, 99),
      saved: typeof raw?.savePercentage === "number" ? raw.savePercentage : -1
    }
  })
  const none = { games: 0, goals: 0, assists: 0, wins: 0, saved: -1 }
  const worth = p => p.position === "G" ? p.games - 1000 : p.goals * 1.001 + p.assists
  // Brothers, and others with the same last name.
  const named = ({ first, who }) =>
    players.filter(p => p.who === who).length > 1 && first ? `${first[0]}. ${who}` : who
  return players.map(p => Object.assign({}, p, { who: named(p) }, lines[p.player] ?? none))
    .sort((a, b) => worth(b) - worth(a))
}

// { key, imperial, metric, value, rank, who }: as in Players.js, with the place
// in the league, and who holds the team's best.
function tracked(raw) {
  const shots = code => Clean.list(raw?.sogSummary, 10).find(zone => zone?.locationCode === code)
  const inZone = raw?.zoneTimeDetails
  const measure = (key, from) => ({
    key, imperial: from?.imperial ?? 0, metric: from?.metric ?? 0, value: from?.value ?? 0,
    rank: Clean.integer(from?.rank, 40), who: Clean.name(from?.overlay?.player?.lastName)
  })
  return [
    measure("speed", raw?.skatingSpeed?.speedMax), measure("shot", raw?.shotSpeed?.topShotSpeed),
    measure("zone", { value: inZone?.offensiveZonePctg, rank: inZone?.offensiveZoneRank }),
    measure("chances", { value: shots("high")?.shots, rank: shots("high")?.shotsRank }),
    measure("bursts", raw?.skatingSpeed?.burstsOver20), measure("distance", raw?.distanceSkated?.total)
  ].filter(m => m.rank && [m.imperial, m.metric, m.value].every(n => typeof n === "number" && n >= 0 && n < 1e6))
}

function story(raw) {
  const slug = Clean.matching(raw?.slug, /^[\w-]{1,200}$/), title = Clean.text(raw?.headline || raw?.title, 160)
  if (!slug || !title) return null
  return {
    title, link: "https://www.nhl.com/news/" + slug, at: Clean.time(raw.contentDate),
    summary: Clean.text(String(raw.summary || "").replace(/\s+/g, " "), 400),
    picture: Clean.matching(raw.thumbnail?.templateUrl, PICTURE).replace("{formatInstructions}", "t_ratio16_9-size20")
  }
}

const ENTITIES = { nbsp: " ", ndash: "–", mdash: "–", rsquo: "’", lsquo: "‘", quot: "\"", amp: "&" }
const ACCENTS = { acute: "\u0301", grave: "\u0300", circ: "\u0302", uml: "\u0308", cedil: "\u0327", caron: "\u030c" }

function decoded(html) {
  return html.replace(/&([A-Za-z])(acute|grave|circ|uml|cedil|caron);/g,
    (all, letter, accent) => (letter + ACCENTS[accent]).normalize("NFC"))
    .replace(/&(\w+);/g, (all, name) => ENTITIES[name] ?? "").replace(/<[^>]*>/g, "")
}

// "<li>10 &ndash;&nbsp;Ron Francis (1981-91, 1998-04)</li>", and after another
// heading some that are only honored: [{ number, who, years }].
function retired(html) {
  const list = String(html || "").slice(0, 20000).split("</ul>")[0]
  return (list.match(/<li>[\s\S]*?<\/li>/g) || []).slice(0, 40)
    .map(item => /^\s*(\d{1,2})\s*[–-]\s*([^(]+?)\s*(?:\(([^)]*)\).*)?$/.exec(decoded(item))).filter(Boolean)
    .map(([, number, who, years]) => ({ number, who: Clean.text(who, 80), years: Clean.text(years, 40) }))
}
