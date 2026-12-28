.pragma library
.import "../data/Details.js" as Details

// Made-up games, for a look at any situation without waiting for it:
//   omarchy-shell omahockey demo pp

const NAMES = [
  "game", "live", "list", "alert", "pp", "pk", "en", "dp", "dp6", "int", "ot", "so", "final", "win",
  "goal", "goalaway", "goalboth", "milestone", "overturn", "panel", "next", "off"
]

// Goals this season in total.
const SCORERS = {
  Aho: { first: "Sebastian", player: "8478427", total: 19 },
  Svechnikov: { first: "Andrei", player: "8480830", total: 16 },
  Jarvis: { first: "Seth", player: "8482093", total: 21 },
  Stankoven: { first: "Logan", player: "8482702", total: 12 },
  Matthews: { first: "Auston", player: "8479318", total: 23 },
  Nylander: { first: "William", player: "8477939", total: 18 }
}
const photo = (team, player) => `https://assets.nhle.com/mugs/nhl/20262027/${team}/${player}.png`

// Only some of them have a page.
function helper(who, team) {
  const player = SCORERS[who]?.player ?? ""
  return { who, player, photo: player && photo(team, player) }
}

const events = rows => rows.map(row => {
  const [period, time, kind, team, number, who, what] = row, mins = row[7] ?? 0, assists = row[8] ?? []
  const { first, total } = SCORERS[who] ?? {}
  return Object.assign(helper(who, team), {
    period, time, kind, team, what, mins, number: String(number),
    major: mins === 5, periodType: "REG", maxRegulation: 3
  }, kind === "goal" ? { first, total, assists: assists.map(name => helper(name, team)) } : {})
})

const EVENTS = events([
  [1, "02:11", "penalty", "CAR", 74, "Slavin", "Hooking", 2],
  [1, "04:12", "goal", "CAR", 20, "Aho", "even", 0, ["Jarvis", "Slavin"]],
  [1, "09:37", "penalty", "TOR", 44, "Rielly", "Tripping", 2],
  [1, "10:51", "goal", "CAR", 37, "Svechnikov", "powerPlay", 0, ["Aho", "Gostisbehere"]],
  [1, "14:05", "penalty", "CAR", 48, "Martinook", "Fighting", 5],
  [2, "02:30", "goal", "TOR", 34, "Matthews", "even", 0, ["Rielly"]],
  [2, "04:02", "penalty", "CAR", "", "", "Too Many Men on the Ice", 2],
  [2, "07:30", "goal", "CAR", 24, "Jarvis", "shortHanded"],
  [2, "09:05", "penalty", "TOR", 23, "Knies", "Goaltender Interference", 2],
  [2, "11:02", "goal", "CAR", 22, "Stankoven", "even", 0, ["Hall", "Blake"]]
])

// For "game": tied late in the third, and what broke the tie.
const TIED = EVENTS.slice(0, 7).concat(events([
  [2, "15:20", "goal", "TOR", 88, "Nylander", "even", 0, ["Tavares"]],
  [3, "18:29", "penalty", "TOR", 44, "Rielly", "Hooking", 2]
]))
const WINNER = events([[3, "19:54", "goal", "CAR", 20, "Aho", "powerPlay", 0, ["Svechnikov", "Jarvis"]]])

const LATE = events([[3, "12:40", "goal", "TOR", 88, "Nylander", "even", 0, ["Matthews"]]])

const SHOOTERS = {
  away: ["Matthews 34", "Nylander 88", "Knies 23", "Rielly 44"],
  home: ["Aho 20", "Svechnikov 37", "Jarvis 24", "Blake 53"]
}

// Everything that happened on the ice in it: kind, side, period, where, and for
// goals who and when.
const MARKS = `goal home 1 82 6 Aho 20 04:12, goal home 1 71 -14 Svechnikov 37 10:51,
  goal home 2 85 -3 Jarvis 24 07:30, goal home 2 75 12 Stankoven 22 11:02, goal away 2 -80 5 Matthews 34 02:30,
  shot home 1 60 20, shot home 1 74 2, shot home 1 52 -24, shot home 1 80 -8, shot home 2 66 -4, shot home 2 77 14,
  shot home 2 58 8, shot home 2 84 3, shot away 1 -62 10, shot away 1 -75 -6, shot away 1 -48 22, shot away 1 -82 2,
  shot away 1 -57 -18, shot away 1 -70 16, shot away 2 -79 -10, shot away 2 -64 -2, shot away 2 -51 -27,
  shot away 2 -85 4, shot away 2 -73 8, shot away 2 -60 26, miss home 1 69 11, miss home 1 46 -9, miss home 2 81 -17,
  miss away 1 -66 -21, miss away 2 -77 12, miss away 2 -44 5, hit home 1 93 -30, hit home 1 -90 28, hit home 2 97 12,
  hit home 2 20 41, hit home 2 -88 -33, hit away 1 91 31, hit away 1 -96 -14, hit away 2 -30 -41, hit away 2 86 -36`
  .split(",").map((mark, i) => {
    const words = mark.trim().split(" "), [kind, side, period] = words, [x, y] = words.slice(3, 5).map(Number)
    const [who, number] = words[5] ? words.slice(5) : SHOOTERS[side][i % SHOOTERS[side].length].split(" ")
    return {
      kind, side, period: Number(period), x, y, turned: period === "2", player: "", who, number,
      time: words[7] ?? `${String(4 + i % 6).padStart(2, "0")}:${10 + i}`,
      type: ["wrist", "snap", "slap", "tip-in", "backhand"][i % 5], miss: kind === "miss" ? "wide" : "",
      feet: Math.round(Math.hypot(x - (side === "home" ? 89 : -89), y))
    }
  }).sort((a, b) => a.period - b.period || a.time.localeCompare(b.time))

// Around that game, as Details.js has it.
function details() {
  const stat = (key, away, home) => ({ key, away, home, part: Details.part(away, home) })
  const goalie = (team, player, who, record, saved, average) =>
    ({ player: String(player), who, record, saved, average, games: 20, photo: photo(team, player) })
  const hot = (team, player, who, value) => ({ player: String(player), who, value, photo: photo(team, player) })
  return {
    id: "2099020001", clips: {}, recap: "", condensed: "", started: true,
    teams: { away: { id: 10, abbrev: "TOR" }, home: { id: 12, abbrev: "CAR" } },
    stars: [
      ["Aho", "CAR", 8478427, 1, 2], ["Svechnikov", "CAR", 8480830, 1, 1], ["Matthews", "TOR", 8479318, 1, 0]
    ].map(([who, team, player, goals, assists]) =>
        ({ player: String(player), who, team, goals, assists, photo: photo(team, player), goalie: false, saved: -1 })),
    stats: [
      stat("sog", 13, 12), Details.successes("powerPlay", [0, 3], [1, 2]),
      stat("faceoffWinningPctg", 0.46, 0.54), stat("hits", 14, 17), stat("blockedShots", 6, 9),
      stat("takeaways", 3, 7), stat("giveaways", 8, 5), stat("pim", 4, 9)
    ],
    tv: [{ network: "HHN", country: "US" }],
    goalies: {
      away: [
        goalie("TOR", 8479361, "Woll", "11-9-3", 0.901, 2.94),
        goalie("TOR", 8482245, "Hildeby", "4-6-2", 0.889, 3.2)
      ],
      home: [
        goalie("CAR", 8481611, "Kochetkov", "18-2-1", 0.913, 1.81),
        goalie("CAR", 8483548, "Bussi", "9-4-2", 0.907, 2.39)
      ]
    },
    hot: [
      { key: "points", away: hot("TOR", 8479318, "Matthews", 6), home: hot("CAR", 8478427, "Aho", 8) },
      { key: "goals", away: hot("TOR", 8477939, "Nylander", 3), home: hot("CAR", 8482093, "Jarvis", 5) }
    ],
    form: { away: [..."WLLOWLWLLW"], home: [..."WWLWOWWLWW"] },
    season: [
      { key: "goalsForPerGamePlayed", away: 3.11, home: 3.97, part: Details.part(3.11, 3.97), ranks: [17, 1] },
      { key: "goalsAgainstPerGamePlayed", away: 3.05, home: 2.11, part: Details.part(3.05, 2.11), ranks: [19, 1] },
      { key: "ppPctg", away: 0.187, home: 0.25, part: Details.part(0.187, 0.25), ranks: [25, 6] },
      { key: "pkPctg", away: 0.779, home: 0.844, part: Details.part(0.779, 0.844), ranks: [18, 3] }
    ],
    out: { away: ["Tanev"], home: ["Deslauriers", "Kotkaniemi"] },
    series: [{ away: "CAR", home: "TOR", awayScore: 3, homeScore: 1 }]
  }
}

// What the league knows beyond the game, as Almanac.qml has it.
function almanac() {
  const near = (player, who, team, kind, now, target) =>
    ({ player, who, team, kind, now, target, playoffs: false, photo: photo(team, player) })
  const line = (team, names) => names.split(" ").map(name => {
    const [who, player, number] = name.split("/")
    return { player, who, first: "", number, photo: photo(team, player) }
  })
  return {
    player: null, team: null,
    milestones: [
      near("8475791", "Hall", "CAR", "assists", 499, 500), near("8480830", "Svechnikov", "CAR", "goals", 197, 200)
    ],
    preview: {
      meetings: { season: { away: 74, home: 67, part: 74 / 141 }, playoffs: { away: 2, home: 4, part: 2 / 6 } },
      lineups: {
        away: {
          forwards: [line("TOR", "Knies/8482720/23 Matthews/8479318/34 Nylander/8477939/88")],
          defense: [line("TOR", "Rielly/8476853/44 Carlo/8478443/25")],
          goalies: line("TOR", "Woll/8479361/60 Hildeby/8482245/35"), scratched: "", injured: "Chris Tanev (upper body)"
        },
        home: {
          forwards: [
            line("CAR", "Carrier/8477478/28 Aho/8478427/20 Svechnikov/8480830/37"),
            line("CAR", "Hall/8475791/71 Stankoven/8482702/22 Blake/8482809/53"),
            line("CAR", "Ehlers/8477940/27 Staal/8473533/11 Jarvis/8482093/24"),
            line("CAR", "Robinson/8480762/50 Jankowski/8476873/77 Martinook/8476921/48")
          ],
          defense: [
            line("CAR", "Slavin/8476958/74 Chatfield/8478970/5"), line("CAR", "Miller/8480817/19 Walker/8480336/26"),
            line("CAR", "Gostisbehere/8476906/4 Nikishin/8482100/21")
          ],
          goalies: line("CAR", "Kochetkov/8481611/52 Bussi/8483548/32"),
          scratched: "Jesperi Kotkaniemi, Nicolas Deslauriers", injured: ""
        }
      }
    }
  }
}

// Some real ones, of better evenings.
function videos() {
  const game = [
    ["CAR at COL | Recap", "6409925531112", 301, "ehmggnnhgauhqgynjabk"],
    ["Gostisbehere wins it in OT", "6409925330112", 54, "nn2qmnrnv1uwyzplsgyx"],
    ["Aho scores a beauty", "6409922755112", 52, "h6za8vc1p6gvxxn2mexq"],
    ["Staal's tip-in goal", "6409922903112", 43, "wbrcyn06kd8vitejhvmb"],
    ["Kochetkov with a great save against T.J. Hughes", "6409921182112", 33, "z6pb41jean4bapyc33uh"],
    ["CAR at COL | Condensed Game", "6409924663112", 598, "zpklnvwfxjiyhxeah4vg"]
  ].map(([title, id, seconds, picture]) => ({
    title, id, seconds, picture: "https://media.d3.nhle.com/image/private/t_ratio16_9-size20/prd/" + picture
  }))
  return { game }
}

// What each has different from a game that's simply on: CAR up 4-1 in the
// second. Some are only steps in a story.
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
    final: { state: "OFF", period: 3, score: [2, 4], events: EVENTS.concat(LATE) },
    horn: { period: 3, seconds: 2 },
    won: { state: "OFF", period: 3, seconds: 0, running: false },
    goal: { score: [1, 5] },
    goalaway: { score: [2, 4] },
    goalboth: { score: [2, 5] },
    overturn: { score: [1, 3] },
    tied: Object.assign({ period: 3, seconds: 9, score: [2, 2], events: TIED }, tab("home", "PP", "5v4", 38)),
    ahead: { period: 3, seconds: 6, running: false, score: [2, 3], events: TIED.concat(WINNER) },
    pulled: Object.assign({ period: 3, seconds: 6, score: [2, 3], events: TIED.concat(WINNER) },
      tab("away", "EN", "6v5")),
    beaten: { state: "OFF", period: 3, seconds: 0, running: false, score: [2, 3], events: TIED.concat(WINNER) }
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
    situation: null, shootout: null, events: EVENTS, marks: MARKS,
    goalies: {
      away: [{ player: "8479361", who: "Woll", photo: photo("TOR", 8479361), saves: 8, shots: 12 }],
      home: [{ player: "8481611", who: "Kochetkov", photo: photo("CAR", 8481611), saves: 12, shots: 13 }]
    },
    best: {
      away: { player: "8479318", who: "Matthews", photo: photo("TOR", 8479318), goals: 1, assists: 0, shots: 4 },
      home: { player: "8478427", who: "Aho", photo: photo("CAR", 8478427), goals: 1, assists: 1, shots: 3 }
    }
  }, different)
}

// The same with the user's own team at home, and their second one or a rival.
function dressed(made, teams) {
  const home = teams[0] ?? "CAR", away = teams[1] ?? (home === "TOR" ? "MTL" : "TOR")
  const theirs = { [made.home.abbrev]: home, [made.away.abbrev]: away }
  made.home.abbrev = home
  made.away.abbrev = away
  made.events = made.events.map(event => Object.assign({}, event, { team: theirs[event.team] }))
  if (made.situation) made.situation.abbrev = theirs[made.situation.abbrev]
  return made
}
function sample(teams, name = "live") { return dressed(game(name), teams) }

// A demo as the readings it goes through, each with the ms since the one before,
// or null for a name there isn't. The panel is about the players of its own two teams.
function story(name, teams = []) {
  if (!NAMES.includes(name)) return null
  const steps = {
    game: [[0, "tied"], [2500, "ahead"], [4000, "pulled"], [6000, "beaten"]],
    win: [[0, "horn"], [2000, "won"]],
    milestone: [[0, "live"], [0, "goal"]],
    panel: [[0, "live"]]
  // A goal is a change from the score before.
  }[name] || (/^(goal|overturn)/.test(name) ? [[0, "live"], [0, name]] : [[0, name]])
  const readings = steps.map(([after, step]) => ({ after, game: sample(name === "panel" ? [] : teams, step) }))
  if (name === "milestone") {
    const { home } = readings[1].game
    readings[1].feat = { who: "Svechnikov", team: home.abbrev, kind: "goals", target: 200 }
  }
  return readings.every(step => step.game) ? readings : null
}

// The list of games around it.
function board(game, now) {
  const line = (id, state, away, awayScore, home, homeScore, more) => Object.assign({
    id, state, start: now, taken: now, tbd: false,
    away: { abbrev: away, score: awayScore }, home: { abbrev: home, score: homeScore },
    period: 0, periodType: "REG", maxRegulation: 3, seconds: -1, running: false, intermission: false
  }, more)
  const playing = [game.away.abbrev, game.home.abbrev]
  return [
    Object.assign({ tbd: false }, game, { taken: now }),
    line("2099021002", "LIVE", "NYI", 2, "BOS", 2, { period: 3, seconds: 412, running: true }),
    line("2099021003", "LIVE", "DET", 0, "NSH", 1, { period: 1, seconds: 640, intermission: true }),
    line("2099021004", "FUT", "VGK", 0, "SEA", 0, { start: now + 3 * 3600000 }),
    line("2099021005", "OFF", "WPG", 3, "MIN", 4, { period: 4, periodType: "OT", seconds: 0 })
  ].filter(({ away, home }, i) => !i || !playing.includes(away.abbrev) && !playing.includes(home.abbrev))
}
