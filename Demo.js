.pragma library

// Made-up games, for looking at every state: omarchy-shell omahockey demo pp

var NAMES = ["live", "list", "alert", "pp", "pk", "en", "dp", "dp6", "int", "ot", "so", "final", "win",
  "goal", "goalaway", "goalboth", "overturn", "next", "off"]

function event(period, time, kind, team, number, who, what, mins, tag) {
  return { period: period, periodType: "REG", maxRegulation: 3, time: time, kind: kind, team: team,
    number: String(number), who: who, what: what, mins: mins || 0, tag: tag || "" }
}

function game(name) {
  var g = {
    id: "2099020001", state: "LIVE", start: Date.now() - 3600000, taken: Date.now(),
    away: { abbrev: "TOR", score: 1, sog: 13 }, home: { abbrev: "CAR", score: 4, sog: 12 },
    period: 2, periodType: "REG", maxRegulation: 3, seconds: 526, running: true,
    intermission: false, situation: null, shootout: null,
    events: [
      event(1, "02:11", "pen", "CAR", 74, "Slavin", "Hooking", 2, "MIN"),
      event(1, "04:12", "goal", "CAR", 20, "Aho", "Goal"),
      event(1, "09:37", "pen", "TOR", 44, "Rielly", "Tripping", 2, "MIN"),
      event(1, "10:51", "goal", "CAR", 37, "Svechnikov", "Power-Play Goal"),
      event(1, "14:05", "pen", "CAR", 48, "Martinook", "Fighting", 5, "MAJ"),
      event(2, "02:30", "goal", "TOR", 34, "Matthews", "Goal"),
      event(2, "04:02", "pen", "CAR", "", "Bench", "Too Many Men on the Ice", 2, "MIN"),
      event(2, "07:30", "goal", "CAR", 24, "Jarvis", "Short-Handed Goal"),
      event(2, "09:05", "pen", "TOR", 23, "Knies", "Goaltender Interference", 2, "MIN"),
      event(2, "11:02", "goal", "CAR", 22, "Stankoven", "Goal")
    ]
  }
  function tab(side, kind, strength, seconds) {
    g.situation = { side: side, kind: kind, abbrev: g[side].abbrev, strength: strength, seconds: seconds }
  }
  switch (name) {
  case "live": case "list": case "alert": break
  case "pp": tab("home", "PP", "5v4", 78); break
  case "pk": tab("away", "PP", "5v4", 95); break
  case "dp": tab("home", "DP", "", -1); break
  case "dp6": tab("home", "DP", "6v5", -1); break
  case "en": g.period = 3; g.seconds = 74; tab("away", "EN", "6v5", -1); break
  case "int": g.intermission = true; g.running = false; g.seconds = 862; break
  case "ot": g.period = 4; g.periodType = "OT"; g.seconds = 211; g.away.score = 4; break
  case "so":
    g.period = 5; g.periodType = "SO"; g.seconds = 0; g.running = false; g.away.score = 4
    g.shootout = { away: [false, true], home: [true] }
    break
  case "final": g.state = "OFF"; g.period = 3; g.away.score = 2; break
  case "horn": g.period = 3; g.seconds = 2; break
  case "won": g.state = "OFF"; g.period = 3; g.seconds = 0; g.running = false; break
  case "goal": g.home.score = 5; break
  case "goalaway": g.away.score = 2; break
  case "goalboth": g.home.score = 5; g.away.score = 2; break
  case "overturn": g.home.score = 3; break
  default: return null
  }
  return g
}

function board(g, now) {
  function line(id, state, away, as, home, hs, more) {
    var m = { id: id, state: state, start: now, tbd: false, away: { abbrev: away, score: as }, home: { abbrev: home, score: hs },
      period: 0, periodType: "REG", maxRegulation: 3, seconds: -1, running: false, intermission: false, taken: now }
    for (var k in more) m[k] = more[k]
    return m
  }
  return [
    line(g.id, g.state, "TOR", g.away.score, "CAR", g.home.score, { period: g.period, periodType: g.periodType,
      seconds: g.seconds, running: g.running, intermission: g.intermission }),
    line("2099021002", "LIVE", "NYI", 2, "BOS", 2, { period: 3, seconds: 412, running: true }),
    line("2099021003", "LIVE", "DET", 0, "NSH", 1, { period: 1, seconds: 640, intermission: true }),
    line("2099021004", "FUT", "VGK", 0, "SEA", 0, { start: now + 3 * 3600000 }),
    line("2099021005", "OFF", "WPG", 3, "MIN", 4, { period: 4, periodType: "OT", seconds: 0 })
  ]
}
