.pragma library
.import "Clean.js" as Clean
.import "Teams.js" as Teams

// standings/now, for what we use of it:
//   records   { CAR: "22-4-3", ... }, wins, losses and overtime losses
//   year      the spring this season ends in
//   clinched  teams sure of a playoff spot
//   over      the regular season is, so the matchups are set
function parse(text) {
  const data = Clean.parseJson(text)
  if (!data || !Array.isArray(data.standings)) return null
  const records = {}, clinched = new Set(), gamesPlayed = new Set()
  let year = 0
  Clean.list(data.standings, 64).filter(Boolean).forEach(row => {
    const abbrev = Clean.abbrev(row.teamAbbrev?.default)
    if (!Teams.find(abbrev)) return
    records[abbrev] = [row.wins, row.losses, row.otLosses].map(n => Clean.integer(n, 99)).join("-")
    // 20262027
    year = year || Number(Clean.matching(String(row.seasonId).slice(4), /^20\d\d$/, 0))
    // x, y, z and p are kinds of clinched; e is eliminated.
    if (/^[xyzp]$/.test(row.clinchIndicator)) clinched.add(abbrev)
    gamesPlayed.add(Clean.integer(row.gamesPlayed, 99))
  })
  return { records, year, clinched: [...clinched], over: clinched.size === 16 && gamesPlayed.size === 1 }
}
