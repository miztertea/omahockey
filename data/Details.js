.pragma library
.import "Clean.js" as Clean

// What there is to know around a game, for whoever opens it: who's in goal and
// who's out before it, the clips and the numbers during it, the stars after.
// From gamecenter/<id>/landing and gamecenter/<id>/right-rail.

// The numbers worth comparing, in order.
const STATS = ["sog", "powerPlay", "faceoffWinningPctg", "hits", "blockedShots", "takeaways", "giveaways", "pim"]

// Per team over the season, in order, and of who's hot lately.
const SEASON = ["goalsForPerGamePlayed", "goalsAgainstPerGamePlayed", "ppPctg", "pkPctg"]
const HOT = ["points", "goals"]

const bothSides = make => ({ away: make("away"), home: make("home") })
const clip = value => Clean.matching(value, /^\d{10,16}$/)
const record = value => Clean.matching(value, /^\d{1,3}(-\d{1,3}){1,3}$/)
const amount = value => typeof value === "number" && value >= 0 && value < 100 ? value : 0
const share = value => typeof value === "number" && value >= 0 && value <= 1 ? value : -1

// A goal's place in clips, for one from the play-by-play too.
function goalKey({ period, time, team }) { return [period, time, team].join(" ") }

// rail can be missing: it's the smaller half. null without a landing.
function parse(landing, rail) {
  const game = Clean.parseJson(landing), id = Clean.id(game?.id)
  if (!id) return null
  const more = Clean.parseJson(rail) || {}, summary = game.summary || {}, info = more.gameInfo || {}
  const names = (list, max) => Clean.list(list, max).map(p => Clean.name(p?.lastName)).filter(Boolean)
  return {
    id,
    // For finding its videos, see Feed.qml.
    started: /^(LIVE|CRIT|FINAL|OFF)$/.test(game.gameState),
    teams: bothSides(side => {
      const team = game[side + "Team"]
      return { id: Clean.integer(team?.id, 999), abbrev: Clean.abbrev(team?.abbrev) }
    }),
    clips: clips(summary.scoring),
    stars: Clean.list(summary.threeStars, 3).map(star).filter(s => s.who),
    recap: clip(more.gameVideo?.threeMinRecap),
    condensed: clip(more.gameVideo?.condensedGame),
    stats: stats(more.teamGameStats),
    tv: Clean.list(game.tvBroadcasts, 20)
      .map(tv => ({ network: Clean.text(tv?.network, 12), country: Clean.text(tv?.countryCode, 2) })),
    goalies: bothSides(side => goalies(game.matchup?.goalieComparison?.[side + "Team"]?.leaders)),
    hot: hot(game.matchup?.skaterComparison?.leaders),
    form: bothSides(side => form(more.last10Record?.[side + "Team"]?.pastGameResults)),
    season: season(more.teamSeasonStats?.awayTeam, more.teamSeasonStats?.homeTeam),
    out: bothSides(side => names(info[side + "Team"]?.scratches, 12)),
    series: series(more.seasonSeries, id)
  }
}

function clips(periods) {
  const found = {}
  Clean.list(periods, 20).forEach(period => {
    Clean.list(period?.goals, 40).forEach(goal => {
      const video = clip(goal?.highlightClip), time = Clean.periodTime(goal?.timeInPeriod)
      const number = Clean.integer(period.periodDescriptor?.number, 20), team = Clean.abbrev(goal?.teamAbbrev?.default)
      if (video && time && team) found[goalKey({ period: number, time, team })] = video
    })
  })
  return found
}

// "S. Gostisbehere", without the initial, like everywhere else.
function lastName(raw) { return Clean.name(raw).replace(/^(\S\.)+ /, "") }

// The two who have played the most, busiest first.
function goalies(raw) {
  return Clean.list(raw, 4)
    .map(g => ({
      player: Clean.id(g?.playerId), who: Clean.name(g?.lastName), photo: Clean.photo(g?.headshot),
      record: record(g?.record),
      games: Clean.integer(g?.gamesPlayed, 99), saved: share(g?.savePctg), average: amount(g?.gaa)
    }))
    .filter(g => g.who && g.record)
    .sort((a, b) => b.games - a.games).slice(0, 2)
}

// { key, away: { player, who, photo, value }, home }: each team's best of the last five.
function hot(raw) {
  const leaders = Clean.list(raw, 10)
  const player = p => ({
    player: Clean.id(p?.playerId), who: lastName(p?.name), photo: Clean.photo(p?.headshot),
    value: Clean.integer(p?.value, 99)
  })
  return HOT.map(key => {
    const best = leaders.find(l => l?.category === key)
    return { key, away: player(best?.awayLeader), home: player(best?.homeLeader) }
  }).filter(({ away, home }) => away.who && home.who)
}

// "W", "L" or "O" for a loss past regulation, the oldest first.
function form(raw) {
  const letters = { W: "W", OTW: "W", SOW: "W", L: "L", OTL: "O", SOL: "O" }
  return Clean.list(raw, 10)
    .map(g => letters[Clean.matching(g?.gameResult, /^(W|OTW|SOW|L|OTL|SOL)$/)]).filter(Boolean).reverse()
}

// As in stats, with both teams' places in the league.
function season(away, home) {
  return SEASON.map(key => {
    const [a, h] = [away, home].map(team => amount(team?.[key]))
    const ranks = [away, home].map(team => Clean.integer(team?.[key + "Rank"], 40))
    return { key, away: a, home: h, part: part(a, h), ranks }
  }).filter(row => row.part >= 0)
}

function star(raw) {
  return {
    player: Clean.id(raw?.playerId), who: lastName(raw?.name), team: Clean.abbrev(raw?.teamAbbrev),
    photo: Clean.photo(raw?.headshot),
    goalie: raw?.position === "G", saved: share(raw?.savePctg),
    goals: Clean.integer(raw?.goals, 20), assists: Clean.integer(raw?.assists, 20)
  }
}

// How much of the two together is the away team's, or -1 when both have none.
function part(away, home) { return away + home > 0 ? away / (away + home) : -1 }

// Two teams' successes, as [how many, of how many], in a row for stats.
function successes(key, away, home) {
  const rate = ([made, tries]) => tries ? made / tries : 0
  return { key, away: away.join("/"), home: home.join("/"), part: part(rate(away), rate(home)) }
}

// { key, away, home, part }
function stats(raw) {
  const rows = Clean.list(raw, 30)
  return STATS.map(key => {
    const row = rows.find(r => r?.category === key)
    if (!row) return null
    const [away, home] = [row.awayValue, row.homeValue]
    if (key === "powerPlay") {
      const both = [away, home].map(value => Clean.matching(value, /^\d{1,2}\/\d{1,2}$/))
      return both.every(Boolean) ? successes(key, ...both.map(value => value.split("/").map(Number))) : null
    }
    if (![away, home].every(n => typeof n === "number" && n >= 0 && n < 1000)) return null
    return { key, away, home, part: part(away, home) }
  }).filter(Boolean)
}

// The meetings already played this season, but for this one:
// [{ day, away, home, awayScore, homeScore }].
function series(raw, id) {
  return Clean.list(raw, 10)
    .filter(g => g && Clean.id(g.id) !== id && /^(OFF|FINAL)$/.test(g.gameState))
    .map(g => ({
      day: Clean.day(g.gameDate),
      away: Clean.abbrev(g.awayTeam?.abbrev), home: Clean.abbrev(g.homeTeam?.abbrev),
      awayScore: Clean.integer(g.awayTeam?.score, 99), homeScore: Clean.integer(g.homeTeam?.score, 99)
    }))
    .filter(g => g.away && g.home)
}

// How many of those a team has won.
function won(games, abbrev) {
  return games.filter(g => (g.homeScore > g.awayScore ? g.home : g.away) === abbrev).length
}
