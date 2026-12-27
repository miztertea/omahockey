.pragma library

// The spring of 2026 as it ended, for a look at a full bracket in December.
function playoffs() {
  const results = {
    A: "BUF A1 4 BOS WC1 2", B: "TBL A2 3 MTL A3 4", C: "CAR M1 4 OTT WC2 0", D: "PIT M2 2 PHI M3 4",
    E: "COL C1 4 LAK WC2 0", F: "DAL C2 2 MIN C3 4", G: "VGK P1 4 UTA WC1 2", H: "EDM P2 2 ANA P3 4",
    I: "BUF A1 3 MTL A3 4", J: "CAR M1 4 PHI M3 0", K: "COL C1 4 MIN C3 1", L: "VGK P1 4 ANA P3 2",
    M: "CAR M1 4 MTL A3 1", N: "COL C1 0 VGK P1 4", O: "CAR M1 4 VGK P1 2"
  }
  const series = {}
  Object.keys(results).forEach(letter => {
    const [top, topSeed, topWins, bottom, bottomSeed, bottomWins] = results[letter].split(" ")
    series[letter] = [
      { abbrev: top, seed: topSeed, wins: Number(topWins) },
      { abbrev: bottom, seed: bottomSeed, wins: Number(bottomWins) }
    ]
  })
  const clinched = "ABCDEFGH".split("").reduce((all, letter) => all.concat(series[letter].map(t => t.abbrev)), [])
  return { year: 2026, clinched, over: true, series }
}
