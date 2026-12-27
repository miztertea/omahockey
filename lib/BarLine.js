.pragma library
.import "../data/Game.js" as Game
.import "../data/Teams.js" as Teams
.import "Format.js" as Format

// What the bar says beside the icon, as [who, when, more]: the teams and the
// score, the time or the clock, and how many other games are on. The settings
// can leave out any of them, which makes it "".

// With nothing left out, for the tooltip.
const FULL = {
  barNextTeams: "both", barNextWhen: "time",
  barLiveTeams: "both", barScore: true, barClock: true, barMore: true
}

// For when there's little room.
function brief(config) {
  return Object.assign({}, config, { barNextWhen: "off", barClock: false, barMore: false })
}

// Whose logo goes with it: the top team's, or another's on the day it plays. If
// the line doesn't name both teams, the logo always says whose game it is.
// game: the one it's about, as a reading, or null. today: it's on, over, or soon.
function logoTeam({ barLogo, barNextTeams, teams }, game, today) {
  if (barLogo !== "auto") return barLogo
  if (!game || (teams.length && !today && barNextTeams === "both")) return teams[0] ?? ""
  return game[Teams.topSide(game, teams)].abbrev
}

function join([who, when, more]) { return [who, when].filter(Boolean).join(" · ") + more }

// A game coming up, from the schedule.
function next(game, config, now, strings, locale) {
  return [
    who(sides(game), config.barNextTeams, false, config, strings),
    when(game, config.barNextWhen, now, strings, locale),
    ""
  ]
}

// The two teams the way a game that's on has them.
function sides({ away, home }) { return { away: { abbrev: away }, home: { abbrev: home } } }

// One that's on or just over: see Schedule.board. others: how many more are on.
function live(game, config, others, strings) {
  const started = Game.isLive(game.state) || Game.isFinal(game.state)
  return [
    who(game, config.barLiveTeams, started && config.barScore, config, strings),
    config.barClock ? clock(game, strings) : "",
    config.barMore && others > 0 ? "  +" + others : ""
  ]
}

function who(game, style, scored, { teams }, strings) {
  const { away, home } = game, atHome = teams.includes(home.abbrev)
  // Told from one side only if it's clear whose.
  if (style === "both" || atHome === teams.includes(away.abbrev)) {
    if (style === "off") return scored ? away.score + "–" + home.score : ""
    return scored ? Format.score(game) : strings.t("matchup").arg(away.abbrev).arg(home.abbrev)
  }
  const [ours, theirs] = atHome ? [home, away] : [away, home]
  return [
    scored ? ours.score + "–" + theirs.score : "",
    style === "off" ? "" : strings.t(atHome ? "vs" : "at").arg(theirs.abbrev)
  ].filter(Boolean).join(" ")
}

function when(game, style, now, strings, locale) {
  if (style === "off") return ""
  if (style === "countdown" && !game.tbd) return Format.countdown(game.start - now, strings)
  const { start } = game, days = Format.daysBetween(now, start), thisWeek = days > 1 && days < 7
  const day = thisWeek ? Format.date(start, locale, "ddd") : Format.day(start, now, strings, locale)
  return day + " " + Format.startTime(game, strings, locale)
}

function clock(game, strings) {
  if (Game.isFinal(game.state)) return Format.final(game, strings)
  if (!Game.isLive(game.state)) return strings.t("pregame")
  if (game.period < 1) return strings.t("live")
  const period = Format.period(game, strings)
  if (game.intermission) return strings.t("intermission").arg(period)
  return game.periodType === "SO" ? period : period + " " + Format.clock(game.seconds)
}
