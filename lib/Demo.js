.pragma library

// Made-up games, for a look at any situation without waiting for it:
//   omarchy-shell omahockey demo pp

const NAMES = [
  "live", "list", "alert", "pp", "pk", "en", "dp", "dp6", "int", "ot", "so", "final", "win",
  "goal", "goalaway", "goalboth", "overturn", "next", "playoffs", "off"
]

const EVENTS = [
  [1, "02:11", "penalty", "CAR", 74, "Slavin", "Hooking", 2],
  [1, "04:12", "goal", "CAR", 20, "Aho", "Goal"],
  [1, "09:37", "penalty", "TOR", 44, "Rielly", "Tripping", 2],
  [1, "10:51", "goal", "CAR", 37, "Svechnikov", "Power-Play Goal"],
  [1, "14:05", "penalty", "CAR", 48, "Martinook", "Fighting", 5],
  [2, "02:30", "goal", "TOR", 34, "Matthews", "Goal"],
  [2, "04:02", "penalty", "CAR", "", "Bench", "Too Many Men on the Ice", 2],
  [2, "07:30", "goal", "CAR", 24, "Jarvis", "Short-Handed Goal"],
  [2, "09:05", "penalty", "TOR", 23, "Knies", "Goaltender Interference", 2],
  [2, "11:02", "goal", "CAR", 22, "Stankoven", "Goal"]
].map(([period, time, kind, team, number, who, what, mins = 0]) => ({
  period, time, kind, team, who, what, mins,
  number: String(number), major: mins === 5, periodType: "REG", maxRegulation: 3
}))

// What each has different from a game that's simply on: CAR up 4-1 in the
// second. "horn" and "won" are the two halves of "win".
function changes(name) {
  const tab = (side, kind, strength, seconds = -1) => ({
    situation: { side, kind, strength, seconds, abbrev: side === "home" ? "CAR" : "TOR" }
  })
  return {
    live: {}, list: {}, alert: {},
    pp: tab("home", "PP", "5v4", 78),
    pk: tab("away", "PP", "5v4", 95),
    dp: tab("home", "DP", ""),
    dp6: tab("home", "DP", "6v5"),
    en: Object.assign({ period: 3, seconds: 74 }, tab("away", "EN", "6v5")),
    int: { intermission: true, running: false, seconds: 862 },
    ot: { period: 4, periodType: "OT", seconds: 211, score: [4, 4] },
    so: {
      period: 5, periodType: "SO", seconds: 0, running: false, score: [4, 4],
      shootout: { away: [false, true], home: [true] }
    },
    final: { state: "OFF", period: 3, score: [2, 4] },
    horn: { period: 3, seconds: 2 },
    won: { state: "OFF", period: 3, seconds: 0, running: false },
    goal: { score: [1, 5] },
    goalaway: { score: [2, 4] },
    goalboth: { score: [2, 5] },
    overturn: { score: [1, 3] }
  }[name]
}

// A reading, as Game.js has them, or null for a name there isn't.
function game(name) {
  const different = changes(name)
  if (!different) return null
  const [away, home] = different.score || [1, 4]
  return Object.assign({
    id: "2099020001", state: "LIVE", start: Date.now() - 3600000, taken: Date.now(),
    away: { abbrev: "TOR", score: away, shots: 13 }, home: { abbrev: "CAR", score: home, shots: 12 },
    period: 2, periodType: "REG", maxRegulation: 3, seconds: 526, running: true, intermission: false,
    situation: null, shootout: null, events: EVENTS
  }, different)
}

// The list of games around it.
function board(game, now) {
  const line = (id, state, away, awayScore, home, homeScore, more) => Object.assign({
    id, state, start: now, taken: now, tbd: false,
    away: { abbrev: away, score: awayScore }, home: { abbrev: home, score: homeScore },
    period: 0, periodType: "REG", maxRegulation: 3, seconds: -1, running: false, intermission: false
  }, more)
  return [
    Object.assign({ tbd: false }, game, { taken: now }),
    line("2099021002", "LIVE", "NYI", 2, "BOS", 2, { period: 3, seconds: 412, running: true }),
    line("2099021003", "LIVE", "DET", 0, "NSH", 1, { period: 1, seconds: 640, intermission: true }),
    line("2099021004", "FUT", "VGK", 0, "SEA", 0, { start: now + 3 * 3600000 }),
    line("2099021005", "OFF", "WPG", 3, "MIN", 4, { period: 4, periodType: "OT", seconds: 0 })
  ]
}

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
