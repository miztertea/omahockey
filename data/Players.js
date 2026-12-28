.pragma library
.import "Clean.js" as Clean

// All about a player, from player/<id>/landing and the league's tracking of
// everyone on the ice, edge/skater-detail/<id> or edge/goalie-detail/<id>.

const number = (value, min, max) => typeof value === "number" && value >= min && value <= max ? value : 0

// What's in each line of the numbers, in order.
const SKATER = ["games", "goals", "assists", "points", "plusMinus"]
const GOALIE = ["games", "wins", "average", "saved", "shutouts"]

function parse(landing, skater, goalie) {
  const p = Clean.parseJson(landing), id = Clean.id(p?.playerId)
  if (!id) return null
  const isGoalie = p.position === "G", draft = p.draftDetails, season = p.featuredStats?.regularSeason?.subSeason
  return {
    id, isGoalie,
    first: Clean.name(p.firstName), who: Clean.name(p.lastName),
    team: Clean.abbrev(p.currentTeamAbbrev), number: String(Clean.integer(p.sweaterNumber, 99) || ""),
    position: Clean.matching(p.position, /^[CLRDG]$/),
    photo: Clean.photo(p.headshot),
    inches: Clean.integer(p.heightInInches, 99), centimeters: Clean.integer(p.heightInCentimeters, 250),
    pounds: Clean.integer(p.weightInPounds, 500), kilograms: Clean.integer(p.weightInKilograms, 250),
    born: Clean.day(p.birthDate),
    from: [Clean.name(p.birthCity), Clean.abbrev(p.birthCountry)].filter(Boolean).join(", "),
    draft: draft ? {
      year: Clean.integer(draft.year, 2100), team: Clean.abbrev(draft.teamAbbrev),
      round: Clean.integer(draft.round, 30), overall: Clean.integer(draft.overallPick, 400)
    } : null,
    columns: isGoalie ? GOALIE : SKATER,
    lines: [["season", season], ["career", p.careerTotals?.regularSeason], ["playoffs", p.careerTotals?.playoffs]]
      .filter(([, raw]) => raw?.gamesPlayed > 0).map(([key, raw]) => Object.assign({ key }, line(raw))),
    recent: Clean.list(p.last5Games, 5).map(recent).filter(g => g.day),
    awards: Clean.list(p.awards, 20)
      .map(a => ({ name: Clean.name(a?.trophy), times: Clean.list(a?.seasons, 40).length })).filter(a => a.name),
    tracked: isGoalie ? trackedGoalie(Clean.parseJson(goalie)) : trackedSkater(Clean.parseJson(skater))
  }
}

function line(raw) {
  return {
    games: Clean.integer(raw.gamesPlayed, 3000), goals: Clean.integer(raw.goals, 2000),
    assists: Clean.integer(raw.assists, 3000), points: Clean.integer(raw.points, 4000),
    plusMinus: number(raw.plusMinus, -999, 999), wins: Clean.integer(raw.wins, 1000),
    average: number(raw.goalsAgainstAvg, 0, 99), saved: number(raw.savePctg, 0, 1),
    shutouts: Clean.integer(raw.shutouts, 300)
  }
}

function recent(raw) {
  const shots = Clean.integer(raw?.shotsAgainst, 199)
  return {
    day: Clean.day(raw?.gameDate), opponent: Clean.abbrev(raw?.opponentAbbrev), home: raw?.homeRoadFlag === "H",
    goals: Clean.integer(raw?.goals, 20), assists: Clean.integer(raw?.assists, 20),
    shots: shots || Clean.integer(raw?.shots, 99), saves: Math.max(0, shots - Clean.integer(raw?.goalsAgainst, 99)),
    time: Clean.matching(raw?.toi, /^\d{1,3}:\d\d$/), decision: Clean.matching(raw?.decision, /^[WLO]$/)
  }
}

// { key, imperial, metric, value, part }: a speed or a distance has the first
// two, anything else the third. part is the share of the league they're ahead of.
function tracked(key, raw) {
  const part = number(raw?.percentile, 0, 1)
  if (!part) return null
  return {
    key, part, imperial: number(raw.imperial, 0, 10000), metric: number(raw.metric, 0, 20000),
    value: number(raw.value, 0, 10000)
  }
}

function trackedSkater(raw) {
  return [
    tracked("speed", raw?.skatingSpeed?.speedMax), tracked("shot", raw?.topShotSpeed),
    tracked("bursts", raw?.skatingSpeed?.burstsOver20), tracked("distance", raw?.totalDistanceSkated)
  ].filter(Boolean)
}

function trackedGoalie(raw) {
  const zones = Clean.list(raw?.shotLocationSummary, 10)
  return [["savedHigh", "high"], ["savedMid", "mid"], ["savedLong", "long"]].map(([key, code]) => {
    const zone = zones.find(z => z?.locationCode === code)
    // The league has a goalie without a save there ahead of everybody.
    return zone?.savePctg ? tracked(key, { value: zone.savePctg, percentile: zone.savePctgPercentile }) : null
  }).filter(Boolean)
}
