.pragma library
.import "Clean.js" as Clean

// What there is to know around a game, for whoever opens it: who's in goal and
// who's out before it, the clips and the numbers during it, the stars after.
// From gamecenter/<id>/landing and gamecenter/<id>/right-rail.

// The numbers worth comparing, in order.
const STATS = ["sog", "powerPlay", "faceoffWinningPctg", "hits", "blockedShots", "takeaways", "giveaways", "pim"]

const bothSides = make => ({ away: make("away"), home: make("home") })
const clip = value => Clean.matching(value, /^\d{10,16}$/)
const record = value => Clean.matching(value, /^\d{1,3}(-\d{1,3}){1,3}$/)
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
    clips: clips(summary.scoring),
    stars: Clean.list(summary.threeStars, 3).map(star).filter(s => s.who),
    recap: clip(more.gameVideo?.threeMinRecap),
    condensed: clip(more.gameVideo?.condensedGame),
    stats: stats(more.teamGameStats),
    tv: Clean.list(game.tvBroadcasts, 20)
      .map(tv => ({ network: Clean.text(tv?.network, 12), country: Clean.text(tv?.countryCode, 2) })),
    goalies: bothSides(side => Clean.list(game.matchup?.goalieComparison?.[side + "Team"]?.leaders, 4)
      .map(g => ({ who: Clean.name(g?.lastName), record: record(g?.record), saved: share(g?.savePctg) }))
      .filter(g => g.who && g.record).slice(0, 2)),
    lastTen: bothSides(side => record(more.last10Record?.[side + "Team"]?.record)),
    powerPlay: bothSides(side => share(more.teamSeasonStats?.[side + "Team"]?.ppPctg)),
    penaltyKill: bothSides(side => share(more.teamSeasonStats?.[side + "Team"]?.pkPctg)),
    out: bothSides(side => names(info[side + "Team"]?.scratches, 12)),
    referees: Clean.list(info.referees, 4).map(r => Clean.name(r?.fullName)).filter(Boolean),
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

function star(raw) {
  return {
    who: Clean.name(raw?.name), team: Clean.abbrev(raw?.teamAbbrev), photo: Clean.photo(raw?.headshot),
    goalie: raw?.position === "G", saved: share(raw?.savePctg),
    goals: Clean.integer(raw?.goals, 20), assists: Clean.integer(raw?.assists, 20)
  }
}

// { key, away, home, part }: part is the away team's of the two together, or -1.
function stats(raw) {
  const rows = Clean.list(raw, 30)
  return STATS.map(key => {
    const row = rows.find(r => r?.category === key)
    if (!row) return null
    const [away, home] = [row.awayValue, row.homeValue]
    if (key === "powerPlay") {
      const text = value => Clean.matching(value, /^\d{1,2}\/\d{1,2}$/)
      return text(away) && text(home) ? { key, away: text(away), home: text(home), part: -1 } : null
    }
    if (![away, home].every(n => typeof n === "number" && n >= 0 && n < 1000)) return null
    return { key, away, home, part: away + home > 0 ? away / (away + home) : -1 }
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
