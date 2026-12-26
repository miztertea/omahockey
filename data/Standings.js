.pragma library
.import "Clean.js" as Clean
.import "Teams.js" as Teams

// The league table. A team here:
//   { abbrev, rank, played, wins, losses, overtime, points, goals, lastTen, streak, clinched }
// where rank is its place in the division, overtime its losses there, goals the
// difference, lastTen a record like "7-2-1" and streak "W3".

// standings/now, for what we use of it:
//   teams     every team, the best of a division first
//   year      the spring this season ends in
//   clinched  teams sure of a playoff spot
//   over      the regular season is, so the matchups are set
function parse(text) {
  const data = Clean.parseJson(text)
  if (!data || !Array.isArray(data.standings)) return null
  const rows = Clean.list(data.standings, 64).filter(Boolean)
  const teams = cleanTable(rows.map(row => ({
    abbrev: row.teamAbbrev?.default, rank: row.divisionSequence, played: row.gamesPlayed,
    wins: row.wins, losses: row.losses, overtime: row.otLosses, points: row.points, goals: row.goalDifferential,
    lastTen: [row.l10Wins, row.l10Losses, row.l10OtLosses].join("-"),
    streak: `${row.streakCode}${row.streakCount}`,
    // x, y, z and p are kinds of clinched; e is eliminated.
    clinched: /^[xyzp]$/.test(row.clinchIndicator)
  })))
  const clinched = teams.filter(team => team.clinched).map(team => team.abbrev)
  // 20262027
  const seasons = rows.map(row => Clean.matching(String(row.seasonId).slice(4), /^20\d\d$/))
  return {
    teams, clinched, year: Number(seasons.find(Boolean) ?? 0),
    over: clinched.length === 16 && new Set(teams.map(team => team.played)).size === 1
  }
}

function cleanTable(rows) {
  return Clean.list(rows, 64).map(clean).filter(Boolean).sort((a, b) => a.rank - b.rank)
}

function clean(raw) {
  const abbrev = Clean.abbrev(raw?.abbrev)
  if (!Teams.find(abbrev)) return null
  const count = value => Clean.integer(value, 199)
  return {
    abbrev, rank: count(raw.rank), played: count(raw.played),
    wins: count(raw.wins), losses: count(raw.losses), overtime: count(raw.overtime), points: count(raw.points),
    goals: Number(Clean.matching(raw.goals, /^-?\d{1,3}$/, 0)),
    lastTen: Clean.matching(raw.lastTen, /^\d{1,2}-\d{1,2}-\d{1,2}$/),
    streak: Clean.matching(raw.streak, /^(W|L|OT)\d{1,2}$/),
    clinched: raw.clinched === true
  }
}

// { CAR: "22-4-3", ... }
function records(teams) {
  const byTeam = {}
  teams.forEach(({ abbrev, wins, losses, overtime }) => { byTeam[abbrev] = [wins, losses, overtime].join("-") })
  return byTeam
}
