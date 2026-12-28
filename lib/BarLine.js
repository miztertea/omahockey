.pragma library
.import "../data/Game.js" as Game
.import "../data/Teams.js" as Teams
.import "Bricks.js" as Bricks
.import "Format.js" as Format

// What the bar says, from a line of the bricks in Bricks.js. Each piece of it is
// { icon }, { logo } with a team, { text }, or { text, mark: true }.
//
// game is one from the schedule or its board, or null without any. about is
// { teams, now, others, table, last, strings, locale }, with the followed teams,
// the most important first, how many more games are on, the standings, and the
// latest game that's over.

// The whole of it, for the tooltip.
const FULL = {
  barNext: ["away.abbrev", "at", "home.abbrev", "dot", "day", "time"],
  barLive: ["away.abbrev", "score", "home.abbrev", "dot", "period", "clock", "more"]
}
// What goes first when there's little room.
const LONG = ["day", "date", "time", "countdown", "tv", "arena", "last", "period", "clock", "situation", "goal", "more"]
function brief(line) { return line.filter(key => !LONG.includes(key)) }

// One brick of a line, whether or not there'd be anything to put it next to.
function piece(line, i, game, about) { return tell(line, i, read(game, about), about) }

function pieces(line, game, about) {
  const seen = read(game, about)
  const told = line.map((_, i) => tell(line, i, seen, about)).filter(piece => piece.icon || piece.logo || piece.text)
  // A mark goes between two things, so not next to one that has nothing to say.
  const kept = told.filter((piece, i) => !piece.mark || (i > 0 && !told[i - 1].mark))
  while (kept.length && kept[kept.length - 1].mark) kept.pop()
  return kept
}

// Words next to each other as one piece.
function joined(list) {
  return list.reduce((all, piece) => {
    const last = all[all.length - 1]
    if (!piece.text || !last?.text) return all.concat(piece)
    return all.slice(0, -1).concat({ text: last.text + " " + piece.text })
  }, [])
}
function text(list) { return list.map(piece => piece.text ?? "").filter(Boolean).join(" ") }

// The game with its two teams the same way wherever it's from, and whose is whose.
function read(game, { teams }) {
  if (!game) return null
  const team = side => game[side].abbrev ? game[side] : { abbrev: game[side], score: 0 }
  const both = { away: team("away"), home: team("home") }, our = Teams.topSide(both, teams)
  return Object.assign({}, game, both, {
    our, their: our === "home" ? "away" : "home", isOurs: teams.includes(both[our].abbrev),
    started: Game.isLive(game.state) || Game.isFinal(game.state)
  })
}
function sideOf(key, game) {
  const [side] = key.split(".")
  return !Bricks.SIDES.includes(side) ? "" : side === "our" || side === "their" ? game[side] : side
}

function tell(line, i, game, about) {
  const key = line[i], [side, part] = key.split("."), { strings, locale, now } = about
  if (Bricks.ICONS[key]) return { icon: Bricks.ICONS[key] }
  if (Bricks.MARKS[key]) return { text: Bricks.MARKS[key], mark: true }
  if (side === "text") return { text: key.slice(5) }
  if (side === "logo") return { logo: part }
  if (!game) return key === "our.logo" && about.teams.length ? { logo: about.teams[0] } : {}
  if (part) {
    const { abbrev, score, shots } = game[sideOf(key, game)], count = n => game.started ? String(n ?? "") : ""
    if (part === "logo") return { logo: abbrev }
    if (Bricks.SEASON.includes(part)) return { text: season(part, abbrev, about) }
    return { text: { abbrev, name: Teams.nickname(abbrev), score: count(score), shots: count(shots) }[part] }
  }
  switch (key) {
  case "at": return { text: versus(line, i, game, strings) }
  case "score":
    if (game.started) return { text: score(line, i, game) }
    return { text: isBetween(line, i, game) && !line.includes("at") ? versus(line, i, game, strings) : "" }
  case "day": return { text: day(game, now, strings, locale) }
  case "date": return { text: Format.date(game.start, locale, "MMM d") }
  case "tv": return { text: Format.channels(game.tv ?? [], locale).split(", ").slice(0, 2).join(", ") }
  case "arena": return { text: game.arena ?? "" }
  case "last": return { text: last(about) }
  case "time": return { text: Format.startTime(game, strings, locale) }
  case "countdown":
    return { text: game.tbd ? Format.startTime(game, strings, locale) : Format.countdown(game.start - now, strings) }
  case "period": return { text: period(game, strings) }
  case "clock": return { text: isTicking(game) ? Format.clock(game.seconds) : "" }
  case "situation": return { text: situation(game, strings) }
  case "goal": return { text: goal(game, strings) }
  case "more": return { text: about.others > 0 ? "+" + about.others : "" }
  }
  return {}
}

function season(part, abbrev, { table, strings }) {
  const row = table.find(team => team.abbrev === abbrev)
  if (!row) return ""
  const { division } = Teams.find(abbrev), short = division === "Metropolitan" ? "bricks.metro" : "division." + division
  const { wins, losses, overtime, rank, points, streak, lastTen, goals } = row
  return {
    record: [wins, losses, overtime].join("-"), streak, lastTen, goals: (goals > 0 ? "+" : "") + goals,
    place: strings.t("bricks.sayPlace").arg(rank).arg(strings.t(short)),
    points: strings.t("bricks.sayPoints").arg(points)
  }[part]
}

// W 8–2 vs PIT
function last({ last: game, teams, strings }) {
  if (!game) return ""
  const atHome = Teams.topSide({ away: { abbrev: game.away }, home: { abbrev: game.home } }, teams) === "home"
  const [ours, theirs] = atHome ? [game.homeScore, game.awayScore] : [game.awayScore, game.homeScore]
  const how = strings.t(ours > theirs ? "stat.wins" : game.extra ? "stat.overtime" : "stat.losses")
  return `${how} ${ours}–${theirs} ` + strings.t(atHome ? "vs" : "at").arg(atHome ? game.away : game.home)
}

// CAR PP 1:23
function situation(game, strings) {
  if (!isTicking(game) || !game.situation) return ""
  const { kind, abbrev, strength, seconds } = game.situation
  if (kind === "PP") {
    return strings.t("bricks.sayPowerPlay").arg(abbrev).arg(seconds >= 0 ? Format.clock(seconds) : strength)
  }
  if (kind === "EN") return strings.t("en").arg(abbrev).arg(strength)
  return kind === "DP" ? strings.t("dp").arg(abbrev) : strength
}

// Stankoven 3rd 7:16
function goal({ events }, strings) {
  const latest = (events ?? []).filter(({ kind }) => kind === "goal").pop()
  return latest ? latest.who + " " + Format.goalTime(latest, strings) : ""
}

// The sides named before a brick, the nearest first, and after it.
function around(line, i, game) {
  const named = keys => keys.map(key => sideOf(key, game)).filter(Boolean)
  return [named(line.slice(0, i).reverse()), named(line.slice(i + 1))]
}

// "TBL @ CAR", but "CAR vs TBL", and "vs TBL" with nobody in front of it.
function versus(line, i, game, strings) {
  const [[before], [after]] = around(line, i, game)
  const atHome = before ? before === "home" : after ? after === "away" : game.our === "home"
  return strings.t(atHome ? "vs" : "at").arg("").trim()
}

function isBetween(line, i, game) {
  const [[before], [after]] = around(line, i, game)
  return !!before && !!after && before !== after
}

// The way around the teams are named, wherever that is in the line: "4–1 vs TOR"
// has the other one first. With nobody named it's our side, if there is one.
function score(line, i, game) {
  const [before, after] = around(line, i, game), other = side => side === "home" ? "away" : "home"
  let first = game.isOurs ? game.our : "away"
  if (isBetween(line, i, game)) first = before[0]
  else if (before.length) first = before.pop()
  else if (after.length) first = after.includes(other(after[0])) ? after[0] : other(after[0])
  return game[first].score + "–" + game[other(first)].score
}

function day({ start }, now, strings, locale) {
  const days = Format.daysBetween(now, start)
  return days > 1 && days < 7 ? Format.date(start, locale, "ddd") : Format.day(start, now, strings, locale)
}

function isTicking(game) {
  return Game.isLive(game.state) && game.period > 0 && !game.intermission && game.periodType !== "SO"
}
function period(game, strings) {
  if (Game.isFinal(game.state)) return Format.final(game, strings)
  if (!Game.isLive(game.state)) return strings.t("pregame")
  if (game.period < 1) return strings.t("live")
  const name = Format.period(game, strings)
  return game.intermission ? strings.t("intermission").arg(name) : name
}
