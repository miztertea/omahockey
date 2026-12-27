.pragma library
.import "Clean.js" as Clean
.import "Teams.js" as Teams

// Past playoffs, game by game. A spring is
//   { year, rounds, series, mvp, scorer, clincher }
// with the names of its rounds, first to last, and its series as
//   { letter, round, won, sides: [{ team, seed }, ...], games }
// where round is a place in rounds, won the side that did, or -1, and a team
//   { abbrev, name, logo, primary, accent }
// as it was that year. A game is { id, day, home, score, overtimes, venue }, with
// home a side and the score in their order. Three people, each null if the
// league doesn't say: mvp { name, team, photo }, scorer { name, team, photo,
// points } and clincher, of the goal that won the Cup, { name, team, period, time }.
//
// All that are over come with the plugin, in springs.json: tools/springs.js
// gets them from the league and packs them, and unpack is the way back.

const LOGOS = "https://assets.nhle.com/logos/"
const MUGS = "https://assets.nhle.com/mugs/nhl/"
const FIRST = 1918
const season = year => `${year - 1}${year}`

// ---- From the league --------------------------------------------------------

// A bracket, the schedule of each of its series, and if there are any, the
// awards, the leaders of that season and its last game. colorsOf gives a logo
// its colors.
function parse(year, colorsOf, bracket, schedules, { awards = "", leaders = "", last = "" } = {}) {
  const data = Clean.parseJson(bracket)
  const known = Clean.list(data?.series, 32).filter(raw => raw?.topSeedTeam && raw.bottomSeedTeam)
  if (!known.length) return null
  const numbers = known.map(raw => Clean.integer(raw.playoffRound, 9))
  const order = numbers.filter((n, i) => numbers.indexOf(n) === i).sort((a, b) => a - b)
  const games = {}
  schedules.map(Clean.parseJson).filter(Boolean).forEach(raw => {
    games[raw.seriesLetter] = Clean.list(raw.games, 12).map(game => readGame(game, raw)).filter(Boolean)
  })
  const series = known.map(raw => ({
    letter: Clean.matching(raw.seriesLetter, /^[A-Z]$/),
    round: order.indexOf(Clean.integer(raw.playoffRound, 9)),
    won: [raw.topSeedTeam.id, raw.bottomSeedTeam.id].indexOf(raw.winningTeamId ?? 0),
    sides: ["top", "bottom"].map(side => ({
      team: readTeam(raw[side + "SeedTeam"], colorsOf),
      seed: readSeed(raw[side + "SeedRankAbbrev"], raw[side + "SeedTeam"].abbrev, year)
    })),
    games: games[raw.seriesLetter] ?? []
  })).filter(({ letter }) => letter).sort((a, b) => a.letter < b.letter ? -1 : 1)
  const titles = order.map(n => known.find(raw => raw.playoffRound === n && raw.seriesTitle)?.seriesTitle)
  const rounds = titles.map(title => Clean.text(title, 40).replace(/^(Eastern|Western) /, ""))
  const numbered = known.reduce((all, raw) => all.concat(raw.topSeedTeam, raw.bottomSeedTeam), [])
  return {
    year, rounds, series, mvp: readMvp(year, awards, numbered), scorer: readScorer(year, leaders),
    clincher: readClincher(last)
  }
}

function readTeam(raw, colorsOf) {
  const logo = Clean.matching(raw.darkLogo, /^https:\/\/assets\.nhle\.com\/logos\/[a-z]+\/svg\/[\w-]+\.svg/)
    .replace(LOGOS, "").replace("/svg/", "/").replace(/(_dark|_light)?\.svg.*$/, "")
  const abbrev = Clean.abbrev(raw.abbrev), { primary, accent } = colorsOf(abbrev, logo.replace(/^.*\//, ""))
  return { abbrev, name: Clean.text(raw.commonName?.default, 30).replace(/ \(\d+\)$/, ""), logo, primary, accent }
}

// "D1" is a division's best. Which division only says something since 2014,
// but for 2021, when they were drawn up anew for a year.
function readSeed(rank, abbrev, year) {
  const [, kind, place] = /^(D|C|L|WC|PCHA|WCHL)(\d{1,2})$/.exec(String(rank)) ?? ["", "", ""]
  if (kind === "PCHA" || kind === "WCHL") return kind
  if (kind === "WC") return kind + place
  const division = kind === "D" && year >= 2014 && year !== 2021 ? Teams.find(abbrev)?.division[0] ?? "" : ""
  return division + place
}

function readGame(raw, { topSeedTeam }) {
  const { awayTeam: away, homeTeam: home } = raw ?? {}
  if (!/^(FINAL|OFF)$/.test(raw?.gameState) || !Clean.id(raw.id) || !home || !away || !topSeedTeam) return null
  // The evening it was there, not the day it was in Greenwich.
  const [hours, minutes] = Clean.matching(raw.easternUTCOffset, /^-0\d:\d\d$/, "-05:00").slice(1).split(":").map(Number)
  const day = new Date(Clean.time(raw.startTimeUTC) - (hours * 60 + minutes) * 60000).toISOString().slice(0, 10)
  const first = home.id === topSeedTeam.id ? home : away, second = first === home ? away : home
  const score = [first, second].map(team => Clean.integer(team.score, 99))
  return {
    id: String(raw.id), day, home: first === home ? 0 : 1, score,
    overtimes: Clean.integer(raw.gameOutcome?.otPeriods, 9), venue: Clean.text(raw.venue?.default, 40)
  }
}

function photoOf(year, team, player) { return team && player ? `${MUGS}${season(year)}/${team}/${player}.png` : "" }

function readMvp(year, text, teams) {
  const won = Clean.list(Clean.parseJson(text)?.data, 3000)
    .find(raw => raw?.trophyId === 7 && raw.status === "WINNER" && String(raw.seasonId) === season(year))
  if (!won) return null
  const team = Clean.abbrev(teams.find(({ id }) => id === won.teamId)?.abbrev)
  return { name: Clean.text(won.fullName, 40), team, photo: photoOf(year, team, Clean.id(won.playerId)) }
}

function readScorer(year, text) {
  const best = Clean.parseJson(text)?.points?.[0], team = Clean.abbrev(best?.teamAbbrev)
  if (!team) return null
  return {
    name: fullName(best), team,
    photo: photoOf(year, team, Clean.id(best.id)), points: Clean.integer(best.value, 99)
  }
}

// The goal that was one more than the other side got.
function readClincher(text) {
  const { summary, awayTeam, homeTeam } = Clean.parseJson(text) ?? {}
  if (!summary || !awayTeam || !homeTeam || awayTeam.score === homeTeam.score) return null
  const winner = awayTeam.score > homeTeam.score ? "away" : "home"
  const enough = Math.min(awayTeam.score, homeTeam.score) + 1
  for (const { periodDescriptor, goals } of Clean.list(summary.scoring, 12).filter(Boolean)) {
    const goal = Clean.list(goals, 30).find(goal => goal?.[winner + "Score"] === enough)
    if (goal) return {
      name: fullName(goal), team: Clean.abbrev(goal.teamAbbrev?.default),
      period: Clean.integer(periodDescriptor?.number, 12), time: Clean.periodTime(goal.timeInPeriod)
    }
  }
  return null
}

// Who scored in one of its games: [{ name, team, period, time, assists, photo,
// score }, ...], with the score after it as [away, home].
function readGoals(text) {
  const data = Clean.parseJson(text)
  if (!data) return null
  return Clean.list(data.summary?.scoring, 12).filter(Boolean).reduce((all, { periodDescriptor, goals }) =>
    all.concat(Clean.list(goals, 30).filter(goal => goal?.teamAbbrev).map(goal => ({
      name: fullName(goal), team: Clean.abbrev(goal.teamAbbrev.default), photo: Clean.photo(goal.headshot),
      period: Clean.integer(periodDescriptor?.number, 12), time: Clean.periodTime(goal.timeInPeriod),
      assists: Clean.list(goal.assists, 2).map(fullName),
      score: [Clean.integer(goal.awayScore, 99), Clean.integer(goal.homeScore, 99)]
    }))), [])
}
function fullName(raw) { return Clean.text(`${raw.firstName?.default ?? ""} ${raw.lastName?.default ?? ""}`, 40) }

// ---- In and out of the file ---------------------------------------------------

// Teams, arenas and the names of rounds are listed once and go by their number.
// A game is six more: days into the year, home, both scores, overtimes and the
// arena, one game after the other. Its id follows from its series and place.
const PER_GAME = 6
const DAY = 24 * 3600000

function pack(springs) {
  const teams = [], venues = [], names = []
  const place = (list, value) => {
    const text = JSON.stringify(value), at = list.findIndex(other => JSON.stringify(other) === text)
    return at < 0 ? list.push(value) - 1 : at
  }
  const packed = springs.map(({ year, rounds, series, mvp, scorer, clincher }) => [
    year, rounds.map(name => place(names, name)),
    series.map(({ letter, round, won, sides, games }) => [
      letter, round, won, games[0] ? Number(games[0].id.slice(6, 9)) : 0,
      ...sides.reduce((all, { team, seed }) => all.concat(
        place(teams, [team.abbrev, team.name, team.logo, team.primary, team.accent]), seed), []),
      games.reduce((all, { day, home, score, overtimes, venue }) => all.concat(
        (Date.parse(day) - Date.UTC(year, 0, 1)) / DAY, home, score, overtimes, place(venues, venue)), [])
    ]),
    mvp && [mvp.name, mvp.team, playerIn(mvp.photo)],
    scorer && [scorer.name, scorer.team, playerIn(scorer.photo), scorer.points],
    clincher && [clincher.name, clincher.team, clincher.period, clincher.time]
  ])
  return { teams, venues, names, springs: packed }
}

function playerIn(photo) { return Number(/(\d+)\.png$/.exec(photo)?.[1] ?? 0) }

function finalOf({ series }) { return series.reduce((last, one) => one.round >= last.round ? one : last) }
// Who won it, or null: nobody did in 1919, when the flu stopped the final.
function champion(spring) {
  const final = finalOf(spring)
  return final.sides[final.won]?.team ?? null
}
function champions(file) {
  const all = {}
  file.springs.forEach(([year, , series]) => {
    const final = series.reduce((last, one) => one[1] >= last[1] ? one : last)
    if (final[2] >= 0) all[year] = teamAt(file, final[4 + 2 * final[2]])
  })
  return all
}

function teamAt(file, at) {
  const [abbrev, name, logo, primary, accent] = file.teams[at]
  return { abbrev, name, logo, primary, accent }
}

function years(file) { return file.springs.map(([year]) => year) }

function unpack(file, wanted) {
  const packed = file.springs.find(([year]) => year === wanted)
  if (!packed) return null
  const [year, rounds, series, mvp, scorer, clincher] = packed
  const games = (number, flat) => Array.from({ length: flat.length / PER_GAME }, (_, i) => {
    const [days, home, first, second, overtimes, venue] = flat.slice(i * PER_GAME, (i + 1) * PER_GAME)
    return {
      id: `${year - 1}03${String(number).padStart(3, "0")}${i + 1}`,
      day: new Date(Date.UTC(year, 0, 1) + days * DAY).toISOString().slice(0, 10),
      home, score: [first, second], overtimes, venue: file.venues[venue]
    }
  })
  return {
    year, rounds: rounds.map(at => file.names[at]),
    series: series.map(([letter, round, won, number, first, firstSeed, second, secondSeed, flat]) => ({
      letter, round, won, games: games(number, flat),
      sides: [{ team: teamAt(file, first), seed: firstSeed }, { team: teamAt(file, second), seed: secondSeed }]
    })),
    mvp: mvp && { name: mvp[0], team: mvp[1], photo: photoOf(year, mvp[1], mvp[2]) },
    scorer: scorer && {
      name: scorer[0], team: scorer[1], photo: photoOf(year, scorer[1], scorer[2]), points: scorer[3]
    },
    clincher: clincher && { name: clincher[0], team: clincher[1], period: clincher[2], time: clincher[3] }
  }
}
