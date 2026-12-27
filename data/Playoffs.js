.pragma library
.import "Clean.js" as Clean
.import "Teams.js" as Teams

// The playoff bracket. All season long the league's bracket feed holds the
// matchups there would be if it ended today; the standings say which of those
// teams have clinched.

// The league letters its series. Eight in the first round, by division; then
// the two series whose winners meet, west on the left of the bracket.
const LETTERS = "ABCDEFGHIJKLMNO".split("")
const FIRST_ROUND = { A: "A", B: "A", C: "M", D: "M", E: "C", F: "C", G: "P", H: "P" }
const FEEDERS = {
  I: ["A", "B"], J: ["C", "D"], K: ["E", "F"], L: ["G", "H"],
  M: ["I", "J"], N: ["K", "L"], O: ["N", "M"]
}
const FINAL = "O"
const WINS_NEEDED = 4

// The same for Bracket.js, whoever is in it.
const SHAPE = LETTERS.map(letter => ({ letter, round: letter < "I" ? 0 : letter < "M" ? 1 : letter < "O" ? 2 : 3 }))
const FROM = LETTERS.reduce((all, letter) => Object.assign(all, { [letter]: FEEDERS[letter] ?? ["", ""] }), {})

// Who's in each half of a first-round series before there's a matchup: a
// division winner has a wild card, second place has third.
function openSeeds(letter) {
  const division = FIRST_ROUND[letter]
  return "ACEG".includes(letter) ? [division + "1", "WC"] : [division + "2", division + "3"]
}

// seedOf gives a known team its seed.
function team(abbrev, seedOf, wins) {
  const known = Teams.find(Clean.abbrev(abbrev))
  if (!known) return { abbrev: "", seed: "", wins: 0 }
  return { abbrev: known.abbrev, seed: seedOf(known), wins: Clean.integer(wins, WINS_NEEDED) }
}

// playoff-bracket/<year> as { A: [{ abbrev, seed, wins }, ...], ... }. The feed
// ranks a team "D1" or "WC1"; with its division that's "M1".
function parse(text) {
  const data = Clean.parseJson(text)
  if (!data || !Array.isArray(data.series)) return null
  const series = {}
  Clean.list(data.series, 32).filter(raw => raw && LETTERS.includes(raw.seriesLetter)).forEach(raw => {
    series[raw.seriesLetter] = ["top", "bottom"].map(side => team(
      raw[side + "SeedTeam"]?.abbrev,
      known => Clean.matching(raw[side + "SeedRankAbbrev"], /^(D[123]|WC[12])$/).replace("D", known.division[0]),
      raw[side + "SeedWins"]))
  })
  return series
}

// { year, clinched, over, series }, as kept in the cache.
function clean(raw) {
  if (!raw || typeof raw !== "object") return null
  const year = Number(Clean.matching(raw.year, /^20\d\d$/, 0))
  if (!year) return null
  const series = {}
  LETTERS.forEach(letter => {
    const sides = Clean.list(raw.series?.[letter], 2).map(t => t ?? {})
    if (sides.length !== 2) return
    series[letter] = sides.map(t =>
      team(t.abbrev, () => Clean.matching(t.seed, /^([AMCP][123]|WC[12])$/), t.wins))
  })
  return {
    year, series, over: raw.over === true,
    clinched: Clean.list(raw.clinched, 32).filter(abbrev => Teams.find(abbrev))
  }
}

// The bracket to draw: every series, with who's in it so far.
//   { year, state, champion, series: { A: [side, side], ... } }
// state is "empty", "projected" while nobody has clinched, "filling" once
// somebody has, and "set" when the matchups are final. A side is
//   { abbrev, seed, wins, locked, won, lost, playing }
// where locked means in the playoffs for sure.
function bracket(playoffs) {
  const { year, clinched, over, series: known } = playoffs ?? { year: 0, clinched: [], over: false, series: {} }
  const set = over || Object.values(known).some(sides => sides.some(t => t.wins > 0))
  const series = {}

  LETTERS.forEach(letter => {
    const given = known[letter] || []
    const sides = FEEDERS[letter]
      ? FEEDERS[letter].map(from => advanced(series[from], given))
      : openSeeds(letter).map((seed, i) => given[i] && given[i].abbrev
        ? Object.assign({ locked: set || clinched.includes(given[i].abbrev) }, given[i])
        : { abbrev: "", seed, wins: 0, locked: false })
    const matched = sides.every(side => side.abbrev !== "")
    series[letter] = sides.map((side, i) => Object.assign(side, {
      won: matched && side.wins === WINS_NEEDED,
      lost: matched && sides[1 - i].wins === WINS_NEEDED,
      playing: matched && set
    }))
  })

  const field = Object.keys(FIRST_ROUND).reduce((all, letter) => all.concat(series[letter]), [])
  return {
    year, series,
    champion: series[FINAL].find(side => side.won)?.abbrev ?? "",
    state: !field.some(side => side.abbrev) ? "empty" : set ? "set"
      : field.some(side => side.locked) ? "filling" : "projected"
  }
}

// The winner of an earlier series, with its wins in this one.
function advanced(from, given) {
  const winner = from.find(side => side.won)
  if (!winner) return { abbrev: "", seed: "", wins: 0, locked: false }
  const { abbrev, seed } = winner
  return { abbrev, seed, wins: given.find(t => t.abbrev === abbrev)?.wins ?? 0, locked: true }
}
