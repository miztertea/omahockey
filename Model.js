.pragma library

// Pure parsing for the NHL web API (api-web.nhle.com). Everything that comes
// back from the network is untrusted: every field is checked, clamped, and
// reduced to plain strings and numbers before the UI sees it.

var API = "https://api-web.nhle.com/v1/"
var LOGO_BASE = "https://assets.nhle.com/logos/nhl/svg/"
var MAX_BYTES = 3000000

// Broadcast colors: p is the team block, a is the shots tab and goal accent.
var COLORS = {
  ANA: { p: "#F47A38", a: "#B9975B" }, BOS: { p: "#FFB81C", a: "#FFB81C" },
  BUF: { p: "#003087", a: "#FFB81C" }, CGY: { p: "#C8102E", a: "#F1BE48" },
  CAR: { p: "#CE1126", a: "#CE1126" }, CHI: { p: "#CF0A2C", a: "#CF0A2C" },
  COL: { p: "#6F263D", a: "#236192" }, CBJ: { p: "#002654", a: "#CE1126" },
  DAL: { p: "#006847", a: "#006847" }, DET: { p: "#CE1126", a: "#CE1126" },
  EDM: { p: "#041E42", a: "#FF4C00" }, FLA: { p: "#041E42", a: "#C8102E" },
  LAK: { p: "#111111", a: "#A2AAAD" }, MIN: { p: "#154734", a: "#A6192E" },
  MTL: { p: "#AF1E2D", a: "#192168" }, NSH: { p: "#FFB81C", a: "#041E42" },
  NJD: { p: "#CE1126", a: "#CE1126" }, NYI: { p: "#00539B", a: "#F47D30" },
  NYR: { p: "#0038A8", a: "#CE1126" }, OTT: { p: "#C52032", a: "#C2912C" },
  PHI: { p: "#F74902", a: "#F74902" }, PIT: { p: "#111111", a: "#FCB514" },
  SJS: { p: "#006D75", a: "#EA7200" }, SEA: { p: "#001628", a: "#68A2B9" },
  STL: { p: "#002F87", a: "#FCB514" }, TBL: { p: "#002868", a: "#002868" },
  TOR: { p: "#00205B", a: "#00205B" }, UTA: { p: "#111111", a: "#6CACE4" },
  VAN: { p: "#00205B", a: "#00843D" }, VGK: { p: "#B4975A", a: "#333F42" },
  WSH: { p: "#041E42", a: "#C8102E" }, WPG: { p: "#041E42", a: "#AC162C" }
}

function colorsFor(abbrev) {
  return COLORS[abbrev] || { p: "#3A3A3A", a: "#5A5A5A" }
}

function luminance(hex) {
  var m = /^#([0-9a-f]{6})$/i.exec(String(hex || ""))
  if (!m) return 0
  var n = parseInt(m[1], 16)
  var c = [(n >> 16) & 255, (n >> 8) & 255, n & 255].map(function(v) {
    v /= 255
    return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
  })
  return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
}

function textOn(hex) {
  return luminance(hex) > 0.4 ? "#111111" : "#FFFFFF"
}

function cleanAbbrev(v) {
  var s = String(v === undefined || v === null ? "" : v).toUpperCase()
  return /^[A-Z]{2,3}$/.test(s) ? s : ""
}

function cleanInt(v, max) {
  var n = Number(v)
  if (!isFinite(n) || n < 0) return 0
  return Math.min(Math.floor(n), max)
}

function cleanId(v) {
  var s = String(v === undefined || v === null ? "" : v)
  return /^\d{6,12}$/.test(s) ? s : ""
}

function cleanState(v) {
  var s = String(v || "")
  return /^(FUT|PRE|LIVE|CRIT|FINAL|OFF|PPD|SUSP|CNCL)$/.test(s) ? s : ""
}

function cleanTime(v) {
  var t = Date.parse(String(v || ""))
  return isFinite(t) ? t : 0
}

function logoUrl(abbrev) {
  var a = cleanAbbrev(abbrev)
  return a ? LOGO_BASE + a + "_dark.svg" : ""
}

function isLive(state) { return state === "LIVE" || state === "CRIT" }
function isFinal(state) { return state === "FINAL" || state === "OFF" }

function parseJson(text) {
  var raw = String(text || "")
  if (!raw || raw.length > MAX_BYTES) return null
  try {
    var v = JSON.parse(raw)
    return v && typeof v === "object" ? v : null
  } catch (e) {
    return null
  }
}

// club-schedule-season/CAR/now -> a short list of plain games.
function parseSchedule(text) {
  var data = parseJson(text)
  if (!data || !Array.isArray(data.games)) return null
  var out = []
  var games = data.games.slice(0, 200)
  for (var i = 0; i < games.length; i++) {
    var g = games[i] || {}
    var id = cleanId(g.id)
    var away = cleanAbbrev(g.awayTeam && g.awayTeam.abbrev)
    var home = cleanAbbrev(g.homeTeam && g.homeTeam.abbrev)
    var start = cleanTime(g.startTimeUTC)
    if (!id || !away || !home || !start) continue
    out.push({
      id: id,
      start: start,
      state: cleanState(g.gameState),
      away: away,
      home: home,
      awayScore: cleanInt(g.awayTeam.score, 99),
      homeScore: cleanInt(g.homeTeam.score, 99)
    })
  }
  out.sort(function(a, b) { return a.start - b.start })
  return out
}

// The game worth watching now: live, about to start, or just started per the
// clock but not yet marked live by the schedule.
function activeGame(games, now) {
  for (var i = 0; i < games.length; i++) {
    var g = games[i]
    if (isLive(g.state) || g.state === "PRE") return g
    var soon = g.start - now < 15 * 60000
    var notStale = now - g.start < 6 * 3600000
    if (g.state === "FUT" && soon && notStale) return g
  }
  return null
}

function upcoming(games, now, count) {
  var out = []
  for (var i = 0; i < games.length && out.length < count; i++) {
    var g = games[i]
    if ((g.state === "FUT" || g.state === "PRE") && g.start > now) out.push(g)
  }
  return out
}

function recentFinal(games, now) {
  for (var i = games.length - 1; i >= 0; i--) {
    var g = games[i]
    if (isFinal(g.state) && now - g.start < 8 * 3600000 && now >= g.start) return g
  }
  return null
}

function mmss(seconds) {
  var s = Math.max(0, Math.ceil(seconds))
  var m = Math.floor(s / 60)
  var r = s % 60
  return m + ":" + (r < 10 ? "0" : "") + r
}

// situationCode is four digits: away goalie, away skaters, home skaters,
// home goalie.
function parseSituation(sit, awayAbbrev, homeAbbrev) {
  if (!sit || typeof sit !== "object") return null
  var code = String(sit.situationCode || "")
  if (!/^[01][3-6][3-6][01]$/.test(code)) return null
  var ag = +code[0], as = +code[1], hs = +code[2], hg = +code[3]
  var bothGoalies = ag === 1 && hg === 1
  // Even strength, and 3v3 in overtime, are the normal state: no tab.
  if (bothGoalies && as === hs && (as === 5 || as === 3)) return null
  var descs = function(team) {
    var d = team && Array.isArray(team.situationDescriptions) ? team.situationDescriptions : []
    return d.slice(0, 4).map(function(x) { return String(x).toUpperCase() })
  }
  var awayD = descs(sit.awayTeam), homeD = descs(sit.homeTeam)
  var side = ""
  var kind = ""
  if (!bothGoalies) {
    // An empty net: the side that pulled its goalie has the extra attacker.
    side = ag === 0 ? "away" : "home"
    kind = "EN"
  } else if (homeD.indexOf("PP") >= 0 || hs > as) {
    side = "home"; kind = "PP"
  } else if (awayD.indexOf("PP") >= 0 || as > hs) {
    side = "away"; kind = "PP"
  }
  var secs = Number(sit.secondsRemaining)
  return {
    side: side,
    kind: kind,
    abbrev: side === "home" ? homeAbbrev : (side === "away" ? awayAbbrev : ""),
    strength: side === "away" ? as + "v" + hs : hs + "v" + as,
    seconds: kind === "PP" && isFinite(secs) && secs > 0 ? Math.min(secs, 600) : -1
  }
}

// gamecenter/<id>/play-by-play (or /landing) -> the scorebug's state. With
// play-by-play the events, the on-ice situation and any delayed penalty
// come from the plays themselves.
function parseLanding(text) {
  var d = parseJson(text)
  if (!d) return null
  var id = cleanId(d.id)
  var away = d.awayTeam || {}, home = d.homeTeam || {}
  var awayAbbrev = cleanAbbrev(away.abbrev), homeAbbrev = cleanAbbrev(home.abbrev)
  if (!id || !awayAbbrev || !homeAbbrev) return null
  var pd = d.periodDescriptor || {}
  var clock = d.clock || {}
  var periodType = /^(REG|OT|SO)$/.test(String(pd.periodType || "")) ? String(pd.periodType) : "REG"
  var maxReg = cleanInt(pd.maxRegulationPeriods || 3, 5) || 3
  var plays = Array.isArray(d.plays) ? d.plays.slice(-1500) : null
  var sit = d.situation && typeof d.situation === "object" ? d.situation : null
  var situation
  if (plays) {
    // The live situation object when the feed has one; otherwise the code on
    // the latest play, which is how a pulled goalie at even strength shows.
    var code = sit && sit.situationCode ? sit.situationCode : latestSituationCode(plays)
    situation = parseSituation({
      situationCode: code,
      awayTeam: sit ? sit.awayTeam : null, homeTeam: sit ? sit.homeTeam : null,
      secondsRemaining: sit ? sit.secondsRemaining : -1
    }, awayAbbrev, homeAbbrev)
    var dp = delayedPenalty(plays, away.id, home.id)
    if (dp) {
      var side = dp === "away" ? "home" : "away"
      var pulled = situation && situation.kind === "EN" && situation.side === side
      situation = {
        side: side, kind: "DP",
        abbrev: side === "home" ? homeAbbrev : awayAbbrev,
        strength: pulled ? situation.strength : "",
        seconds: -1
      }
    }
  } else {
    situation = parseSituation(sit, awayAbbrev, homeAbbrev)
  }
  return {
    id: id,
    state: cleanState(d.gameState),
    start: cleanTime(d.startTimeUTC),
    away: { abbrev: awayAbbrev, score: cleanInt(away.score, 99), sog: cleanInt(away.sog, 199) },
    home: { abbrev: homeAbbrev, score: cleanInt(home.score, 99), sog: cleanInt(home.sog, 199) },
    period: cleanInt(pd.number, 20),
    periodType: periodType,
    maxRegulation: cleanInt(pd.maxRegulationPeriods || 3, 5) || 3,
    seconds: cleanInt(clock.secondsRemaining, 3600),
    running: clock.running === true,
    intermission: clock.inIntermission === true,
    situation: situation,
    shootout: plays ? shootoutFromPlays(plays, away.id, home.id) : null,
    events: plays ? eventsFromPlays(plays, d, awayAbbrev, homeAbbrev, maxReg)
      : parseEvents(d.summary, maxReg)
  }
}

// Shootout attempts in order, per side: true for a goal. null if there's
// been no shootout.
var SO_ATTEMPTS = { "goal": true, "shot-on-goal": true, "missed-shot": true, "failed-shot-attempt": true }

function shootoutFromPlays(plays, awayId, homeId) {
  var away = [], home = [], any = false
  for (var i = 0; i < plays.length; i++) {
    var pl = plays[i] || {}
    var pd = pl.periodDescriptor || {}
    if (pd.periodType !== "SO") continue
    any = true
    if (!SO_ATTEMPTS[pl.typeDescKey]) continue
    var o = pl.details ? String(pl.details.eventOwnerTeamId) : ""
    var goal = pl.typeDescKey === "goal"
    if (o === String(awayId) && away.length < 30) away.push(goal)
    else if (o === String(homeId) && home.length < 30) home.push(goal)
  }
  return any ? { away: away, home: home } : null
}

function soGoals(list) {
  var n = 0
  for (var i = 0; i < (list || []).length; i++) if (list[i]) n++
  return n
}

function validCode(c) {
  return /^[01][3-6][3-6][01]$/.test(String(c || ""))
}

// After a penalty call or a goal the goalie goes straight back in, but the
// whistle's play still carries the extra-attacker code: put him back.
var GOALIE_BACK = { "penalty": true, "goal": true }

function latestSituationCode(plays) {
  for (var i = plays.length - 1; i >= 0; i--) {
    var c = plays[i] && plays[i].situationCode
    if (!validCode(c)) continue
    c = String(c)
    var last = plays[plays.length - 1] || {}
    if (GOALIE_BACK[last.typeDescKey]) {
      var ag = +c[0], as = +c[1], hs = +c[2], hg = +c[3]
      if (ag === 0) { ag = 1; as = Math.max(3, as - 1) }
      if (hg === 0) { hg = 1; hs = Math.max(3, hs - 1) }
      c = "" + ag + as + hs + hg
    }
    return c
  }
  return ""
}

// A delayed penalty is on while its arm is up: from the delayed-penalty play
// until the whistle (a stoppage, the penalty itself, a goal, a faceoff, or
// the end of the period). Returns the side that will be penalized.
var DP_ENDS = { "stoppage": true, "penalty": true, "goal": true, "faceoff": true,
  "period-end": true, "game-end": true, "delayed-penalty": false }

function delayedPenalty(plays, awayId, homeId) {
  for (var i = plays.length - 1; i >= 0; i--) {
    var pl = plays[i] || {}
    var kind = String(pl.typeDescKey || "")
    if (kind === "delayed-penalty") {
      var owner = pl.details ? String(pl.details.eventOwnerTeamId) : ""
      return owner === String(awayId) ? "away" : owner === String(homeId) ? "home" : ""
    }
    if (DP_ENDS[kind]) return ""
  }
  return ""
}

// ---- Goals and power-play penalties for the event tray ------------------

function cleanText(v, max) {
  var s = String(v === undefined || v === null ? "" : v).replace(/[\x00-\x1f\x7f]/g, "").trim()
  return s.length > max ? s.slice(0, max) : s
}

function localized(v) {
  return v && typeof v === "object" ? cleanText(v["default"], 40) : cleanText(v, 40)
}

function cleanClock(v) {
  var s = String(v || "")
  return /^\d{1,2}:\d{2}$/.test(s) ? s : ""
}

function clockToSeconds(s) {
  var m = /^(\d{1,2}):(\d{2})$/.exec(s)
  return m ? (+m[1]) * 60 + (+m[2]) : 0
}

// Penalties that put a team a man down. Misconducts don't. Fights are
// listed too, even though they usually offset.
var PP_PENALTIES = { MIN: true, MAJ: true, BEN: true, MAT: true }

// The NHL feed's descKeys -> the rulebook names, in title case.
var INFRACTIONS = {
  "high-sticking": "High-Sticking", "high-sticking-double-minor": "High-Sticking",
  "hooking": "Hooking", "holding": "Holding", "holding-the-stick": "Holding the Stick",
  "tripping": "Tripping", "slashing": "Slashing", "roughing": "Roughing",
  "roughing-removing-opponents-helmet": "Roughing", "cross-checking": "Cross-Checking",
  "interference": "Interference", "interference-goalkeeper": "Goaltender Interference",
  "boarding": "Boarding", "charging": "Charging", "elbowing": "Elbowing", "kneeing": "Kneeing",
  "spearing": "Spearing", "spearing-double-minor": "Spearing", "butt-ending": "Butt-Ending",
  "butt-ending-double-minor": "Butt-Ending", "head-butting": "Head-Butting", "clipping": "Clipping",
  "illegal-check-to-head": "Illegal Check to the Head", "checking-from-behind": "Checking from Behind",
  "fighting": "Fighting", "instigator": "Instigating", "aggressor": "Aggressor",
  "delaying-game": "Delay of Game", "delaying-game-puck-over-glass": "Delay of Game",
  "delaying-game-unsuccessful-challenge": "Delay of Game", "delaying-game-face-off-violation": "Delay of Game",
  "delaying-game-smothering-puck": "Delay of Game", "delaying-game-equipment": "Delay of Game",
  "too-many-men-on-the-ice": "Too Many Men on the Ice", "unsportsmanlike-conduct": "Unsportsmanlike Conduct",
  "embellishment": "Embellishment", "closing-hand-on-puck": "Closing Hand on Puck",
  "throwing-equipment": "Throwing Equipment", "abuse-of-officials": "Abuse of Officials",
  "illegal-equipment": "Illegal Equipment", "broken-stick": "Playing with a Broken Stick",
  "goalkeeper-displaced-net": "Delay of Game", "puck-thrown-forward-goalkeeper": "Delay of Game",
  "leaving-penalty-box": "Leaving the Penalty Box", "illegal-substitution": "Illegal Substitution",
  "match-penalty": "Match Penalty"
}

// Small words stay lower case in a title, except at the start.
var SMALL_WORDS = { a: true, an: true, and: true, "for": true, from: true, of: true, on: true, the: true, to: true, with: true }

function titleCase(s) {
  return String(s || "").split(" ").map(function(w, i) {
    if (!w) return w
    if (i > 0 && SMALL_WORDS[w]) return w
    return w.split("-").map(function(p) { return p.charAt(0).toUpperCase() + p.slice(1) }).join("-")
  }).join(" ")
}

function infraction(key) {
  var k = cleanText(key, 60).toLowerCase()
  if (INFRACTIONS[k]) return INFRACTIONS[k]
  // Anything new: "some-new-thing" -> "Some New Thing".
  return titleCase(k.replace(/-double-minor$/, "").replace(/-/g, " "))
}

var GOAL_NAMES = { GOAL: "Goal", PPG: "Power-Play Goal", SHG: "Short-Handed Goal", ENG: "Empty-Net Goal" }

function sweater(v) {
  var n = Number(v)
  return isFinite(n) && n >= 0 && n < 100 ? String(Math.floor(n)) : ""
}

function periodOf(pd, maxRegulation) {
  pd = pd || {}
  return {
    period: cleanInt(pd.number, 20),
    periodType: /^(REG|OT|SO)$/.test(String(pd.periodType || "")) ? String(pd.periodType) : "REG",
    maxRegulation: maxRegulation
  }
}

// landing.summary -> [{ period, periodType, maxRegulation, time, kind, team,
// who, number, what, tag, mins }] in game order. kind is "goal" or "pen";
// who is the last name as the league spells it, what the official term.
function parseEvents(summary, maxRegulation) {
  if (!summary || typeof summary !== "object") return []
  var out = []

  var scoring = Array.isArray(summary.scoring) ? summary.scoring.slice(0, 12) : []
  for (var i = 0; i < scoring.length; i++) {
    var per = scoring[i] || {}
    var p = periodOf(per.periodDescriptor, maxRegulation)
    if (p.periodType === "SO") continue
    var goals = Array.isArray(per.goals) ? per.goals.slice(0, 30) : []
    for (var j = 0; j < goals.length; j++) {
      var g = goals[j] || {}
      var team = cleanAbbrev(g.teamAbbrev && g.teamAbbrev["default"])
      var time = cleanClock(g.timeInPeriod)
      if (!team || !time) continue
      var strength = String(g.strength || "")
      var tag = g.goalModifier === "empty-net" ? "ENG"
        : strength === "pp" ? "PPG" : strength === "sh" ? "SHG" : "GOAL"
      out.push({
        period: p.period, periodType: p.periodType, maxRegulation: p.maxRegulation,
        time: time, kind: "goal", team: team,
        who: localized(g.lastName) || localized(g.name), number: sweater(g.sweaterNumber),
        what: GOAL_NAMES[tag], tag: tag
      })
    }
  }

  var pens = []
  var penalties = Array.isArray(summary.penalties) ? summary.penalties.slice(0, 12) : []
  for (i = 0; i < penalties.length; i++) {
    per = penalties[i] || {}
    p = periodOf(per.periodDescriptor, maxRegulation)
    var list = Array.isArray(per.penalties) ? per.penalties.slice(0, 60) : []
    for (j = 0; j < list.length; j++) {
      var x = list[j] || {}
      var type = String(x.type || "")
      var cb = x.committedByPlayer
      var pen = penaltyEvent(p, x.timeInPeriod, cleanAbbrev(x.teamAbbrev && x.teamAbbrev["default"]),
        type, x.duration, x.descKey,
        type === "BEN" || !cb ? "" : localized(cb.lastName), type === "BEN" || !cb ? "" : sweater(cb.sweaterNumber))
      if (pen) pens.push(pen)
    }
  }
  return finishEvents(out, pens)
}

function penaltyEvent(p, timeInPeriod, team, type, duration, descKey, who, number) {
  if (!PP_PENALTIES[type]) return null
  var time = cleanClock(timeInPeriod)
  if (!team || !time) return null
  var mins = cleanInt(duration, 10)
  var fight = /^fighting/.test(String(descKey || "").toLowerCase())
  return {
    period: p.period, periodType: p.periodType, maxRegulation: p.maxRegulation,
    time: time, kind: "pen", team: team,
    // A bench minor goes against the bench, not a player.
    who: type === "BEN" ? "Bench" : (who || team), number: type === "BEN" ? "" : (number || ""),
    what: fight ? "Fighting" : infraction(descKey),
    tag: type === "MAJ" || type === "MAT" ? "MAJ" : "MIN",
    mins: mins, fight: fight
  }
}

// Drops offsetting penalties (equal time to both sides at the same moment:
// no power play; fights stay either way) and puts everything in game order.
function finishEvents(goals, pens) {
  var out = goals.slice()
  var moments = {}
  var order = []
  for (var i = 0; i < pens.length; i++) {
    var key = pens[i].period + "/" + pens[i].time
    if (!moments[key]) { moments[key] = []; order.push(key) }
    moments[key].push(pens[i])
  }
  for (i = 0; i < order.length; i++) {
    var at = moments[order[i]]
    var byTeam = {}
    for (var k = 0; k < at.length; k++)
      if (!at[k].fight) byTeam[at[k].team] = (byTeam[at[k].team] || 0) + at[k].mins
    var teams = Object.keys(byTeam)
    var offset = teams.length === 2 && byTeam[teams[0]] === byTeam[teams[1]]
    for (k = 0; k < at.length; k++) if (at[k].fight || !offset) out.push(at[k])
  }
  out.sort(function(a, b) {
    return a.period - b.period || clockToSeconds(a.time) - clockToSeconds(b.time)
  })
  return out.slice(-150)
}

// play-by-play plays -> the same events as parseEvents.
function eventsFromPlays(plays, d, awayAbbrev, homeAbbrev, maxRegulation) {
  var names = {}
  var roster = Array.isArray(d.rosterSpots) ? d.rosterSpots.slice(0, 120) : []
  for (var i = 0; i < roster.length; i++) {
    var r = roster[i] || {}
    var pid = cleanId(r.playerId)
    if (pid) names[pid] = { name: localized(r.lastName), number: sweater(r.sweaterNumber) }
  }
  var awayId = String(d.awayTeam && d.awayTeam.id), homeId = String(d.homeTeam && d.homeTeam.id)
  function teamOf(det) {
    var o = det ? String(det.eventOwnerTeamId) : ""
    return o === awayId ? awayAbbrev : o === homeId ? homeAbbrev : ""
  }
  var goals = [], pens = []
  for (i = 0; i < plays.length; i++) {
    var pl = plays[i] || {}
    var kind = pl.typeDescKey
    if (kind !== "goal" && kind !== "penalty") continue
    var det = pl.details || {}
    var p = periodOf(pl.periodDescriptor, maxRegulation)
    var team = teamOf(det)
    if (kind === "goal") {
      if (p.periodType === "SO") continue
      var time = cleanClock(pl.timeInPeriod)
      if (!team || !time) continue
      // The code on a goal is the situation it was scored in.
      var tag = "GOAL"
      var c = String(pl.situationCode || "")
      if (validCode(c)) {
        var home = team === homeAbbrev
        var mine = home ? +c[2] : +c[1], theirs = home ? +c[1] : +c[2]
        var theirGoalie = home ? +c[0] : +c[3]
        tag = theirGoalie === 0 ? "ENG" : mine > theirs ? "PPG" : mine < theirs ? "SHG" : "GOAL"
      }
      var scorer = names[cleanId(det.scoringPlayerId)] || { name: team, number: "" }
      goals.push({
        period: p.period, periodType: p.periodType, maxRegulation: p.maxRegulation,
        time: time, kind: "goal", team: team,
        who: scorer.name, number: scorer.number, what: GOAL_NAMES[tag], tag: tag
      })
    } else {
      var type = String(det.typeCode || "")
      var by = names[cleanId(det.committedByPlayerId)] || { name: "", number: "" }
      var pen = penaltyEvent(p, pl.timeInPeriod, team, type, det.duration, det.descKey, by.name, by.number)
      if (pen) pens.push(pen)
    }
  }
  return finishEvents(goals, pens)
}

// "1st", "2nd", "OT", "2OT", "SO" as keys for the plugin's catalog.
function periodKey(g) {
  if (!g) return ""
  if (g.periodType === "SO") return "period.so"
  if (g.periodType === "OT" || g.period > g.maxRegulation) {
    var n = g.period - g.maxRegulation
    return n > 1 ? "period.otN" : "period.ot"
  }
  return "period." + Math.max(1, Math.min(g.period, 3))
}

// standings/now -> { "CAR": "22-4-3", ... }
function parseStandings(text) {
  var data = parseJson(text)
  if (!data || !Array.isArray(data.standings)) return null
  var out = {}
  var rows = data.standings.slice(0, 64)
  for (var i = 0; i < rows.length; i++) {
    var r = rows[i] || {}
    var a = cleanAbbrev(r.teamAbbrev && r.teamAbbrev.default)
    if (!a) continue
    out[a] = cleanInt(r.wins, 99) + "-" + cleanInt(r.losses, 99) + "-" + cleanInt(r.otLosses, 99)
  }
  return out
}
