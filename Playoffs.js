.pragma library
.import "Model.js" as Model
.import "League.js" as League

// The playoff bracket, from two of the league's feeds. All season long the
// bracket feed holds the matchups there would be if it ended today; the
// standings say which of those teams have clinched.

// Series by letter: the first round's two seeds, and for the rest the two
// series whose winners meet. The west is on the left of the bracket.
var FIRST = { A: "A", B: "A", C: "M", D: "M", E: "C", F: "C", G: "P", H: "P" }
var FEEDS = { I: ["A", "B"], J: ["C", "D"], K: ["E", "F"], L: ["G", "H"], M: ["J", "I"], N: ["K", "L"], O: ["N", "M"] }
var LETTERS = "ABCDEFGHIJKLMNO".split("")
var LETTER_OF = { Atlantic: "A", Metropolitan: "M", Central: "C", Pacific: "P" }

function known(v) { var a = Model.cleanAbbrev(v); return League.team(a) ? a : "" }

// standings/now -> { year, clinched, over }. over: everybody has played the
// same number of games and the field is full, so the matchups are set.
function parseStandings(text) {
  var data = Model.parseJson(text)
  if (!data || !Array.isArray(data.standings)) return null
  var year = 0, clinched = [], played = {}
  data.standings.slice(0, 64).forEach(function(r) {
    r = r || {}
    var a = known(r.teamAbbrev && r.teamAbbrev.default)
    if (!a) return
    year = year || cleanYear(Number(String(r.seasonId).slice(4)))
    played[Model.cleanInt(r.gamesPlayed, 99)] = true
    if (/^[xyzp]$/.test(String(r.clinchIndicator || "")) && clinched.indexOf(a) < 0) clinched.push(a)
  })
  return year ? { year: year, clinched: clinched, over: clinched.length === 16 && Object.keys(played).length === 1 } : null
}

function cleanYear(v) { return typeof v === "number" && v >= 2000 && v <= 2100 && v % 1 === 0 ? v : 0 }

function seedOf(abbrev, rank) {
  var m = /^(D([123])|WC[12])$/.exec(String(rank || ""))
  if (!m) return ""
  return m[2] ? LETTER_OF[League.team(abbrev).division] + m[2] : m[1]
}

// playoff-bracket/<year> -> { A: [{ abbrev, seed, wins }, ...], ... }
function parseBracket(text) {
  var data = Model.parseJson(text)
  if (!data || !Array.isArray(data.series)) return null
  var out = {}
  data.series.slice(0, 32).forEach(function(s) {
    s = s || {}
    if (LETTERS.indexOf(s.seriesLetter) < 0) return
    out[s.seriesLetter] = ["top", "bottom"].map(function(k) {
      var a = known((s[k + "SeedTeam"] || {}).abbrev)
      return { abbrev: a, seed: a ? seedOf(a, s[k + "SeedRankAbbrev"]) : "", wins: a ? Model.cleanInt(s[k + "SeedWins"], 4) : 0 }
    })
  })
  return out
}

// What readCache in League.js gets back from the file: checked like the rest.
function clean(p) {
  if (!p || typeof p !== "object" || !cleanYear(p.year)) return null
  var series = {}, from = p.series && typeof p.series === "object" ? p.series : {}
  LETTERS.forEach(function(l) {
    if (!Array.isArray(from[l]) || from[l].length !== 2) return
    series[l] = from[l].map(function(t) {
      var a = known(t && t.abbrev)
      return { abbrev: a, seed: a && /^([AMCP][123]|WC[12])$/.test(String(t.seed)) ? String(t.seed) : "", wins: a ? Model.cleanInt(t.wins, 4) : 0 }
    })
  })
  return {
    year: p.year, over: p.over === true, series: series,
    clinched: (Array.isArray(p.clinched) ? p.clinched.slice(0, 32) : []).map(known).filter(function(a) { return a })
  }
}

// The bracket to draw: every series, with who's in it so far.
// { year, state, champion, series: { A: [{ abbrev, seed, wins, locked, won, lost, on }] } }
// state: "empty", "projected" while nobody has clinched, "filling" once
// somebody has, or "set". locked: in the playoffs for sure.
function bracket(p) {
  p = p || { year: 0, clinched: [], over: false, series: {} }
  var begun = LETTERS.some(function(l) { return (p.series[l] || []).some(function(t) { return t.wins > 0 }) })
  var set = p.over || begun
  var out = {}, any = false, locks = false

  function finish(sides) {
    var full = sides[0].abbrev && sides[1].abbrev
    sides.forEach(function(t, i) {
      t.won = !!full && t.wins === 4
      t.lost = !!full && sides[1 - i].wins === 4
      t.on = !!full && set
    })
    return sides
  }
  function winner(l) { return out[l].filter(function(t) { return t.won })[0] || null }

  LETTERS.forEach(function(l) {
    var given = p.series[l] || []
    if (FIRST[l]) {
      var high = l === "A" || l === "C" || l === "E" || l === "G"
      out[l] = finish([0, 1].map(function(i) {
        var t = given[i]
        if (t && t.abbrev) {
          var locked = set || p.clinched.indexOf(t.abbrev) >= 0
          any = true
          locks = locks || locked
          return { abbrev: t.abbrev, seed: t.seed, wins: t.wins, locked: locked }
        }
        return { abbrev: "", seed: high ? (i ? "WC" : FIRST[l] + "1") : FIRST[l] + (i ? "3" : "2"), wins: 0, locked: false }
      }))
      return
    }
    out[l] = finish(FEEDS[l].map(function(from) {
      var w = winner(from)
      if (!w) return { abbrev: "", seed: "", wins: 0, locked: false }
      var here = given.filter(function(t) { return t.abbrev === w.abbrev })[0]
      return { abbrev: w.abbrev, seed: w.seed, wins: here ? here.wins : 0, locked: true }
    }))
  })
  var champion = winner("O")
  return { year: p.year, state: !any ? "empty" : set ? "set" : locks ? "filling" : "projected", champion: champion ? champion.abbrev : "", series: out }
}

// Last spring's, as it ended: for a look at a full one in December.
function demo() {
  var rows = {
    A: "BUF A1 4 BOS WC1 2", B: "TBL A2 3 MTL A3 4", C: "CAR M1 4 OTT WC2 0", D: "PIT M2 2 PHI M3 4",
    E: "COL C1 4 LAK WC2 0", F: "DAL C2 2 MIN C3 4", G: "VGK P1 4 UTA WC1 2", H: "EDM P2 2 ANA P3 4",
    I: "BUF A1 3 MTL A3 4", J: "CAR M1 4 PHI M3 0", K: "COL C1 4 MIN C3 1", L: "VGK P1 4 ANA P3 2",
    M: "CAR M1 4 MTL A3 1", N: "COL C1 0 VGK P1 4", O: "CAR M1 4 VGK P1 2"
  }
  var series = {}, clinched = []
  for (var l in rows) {
    var r = rows[l].split(" ")
    series[l] = [{ abbrev: r[0], seed: r[1], wins: Number(r[2]) }, { abbrev: r[3], seed: r[4], wins: Number(r[5]) }]
    if (FIRST[l]) clinched.push(r[0], r[3])
  }
  return { year: 2026, clinched: clinched, over: true, series: series }
}
