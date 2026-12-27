.pragma library
.import "Clean.js" as Clean

// Every game two teams have played, from the league's record book, which has it
// from the home team's side: { season, playoffs }, each { away, home, part }
// with the wins of either, or null if they never met.

const TYPES = { season: 2, playoffs: 3 }

function parse(text) {
  const rows = Clean.list(Clean.parseJson(text)?.data, 10)
  const wins = type => {
    const row = rows.find(r => r?.gameTypeId === type)
    if (!row) return null
    const home = Clean.integer(row.totalWins, 2000)
    const away = Clean.integer(row.totalLosses, 2000) + Clean.integer(row.totalOtLosses, 2000)
    return away + home ? { away, home, part: away / (away + home) } : null
  }
  return { season: wins(TYPES.season), playoffs: wins(TYPES.playoffs) }
}
