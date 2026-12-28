.pragma library
.import QtQml as Qml

// Games in words. strings is the plugin's Translations, and locale the name of
// the one Omarchy formats in.

// 7:00 PM. Qt puts a narrow no-break space before the PM; fonts that lack it
// borrow one, which shifts the whole line.
function timeOfDay(ms, locale) {
  return new Date(ms).toLocaleTimeString(Qt.locale(locale), Qml.Locale.ShortFormat)
    .replace(/[\u202f\u2009\u00a0]/g, " ")
}

function date(ms, locale, format = "ddd MMM d") {
  return new Date(ms).toLocaleDateString(Qt.locale(locale), format)
}

// Midnights between two times. By the calendar, as a day can have 23 hours.
function daysBetween(from, to) {
  const midnight = ms => new Date(ms).setHours(0, 0, 0, 0)
  return Math.round((midnight(to) - midnight(from)) / 86400000)
}

// Yesterday, Today, Tomorrow, or Sat Dec 26.
function day(ms, now, strings, locale) {
  const name = { "-1": "yesterday", 0: "today", 1: "tomorrow" }[daysBetween(now, ms)]
  return name ? strings.t(name) : date(ms, locale)
}

function startTime(game, strings, locale) {
  return game.tbd ? strings.t("tbd") : timeOfDay(game.start, locale)
}

// The channels where you are, or all of them.
function channels(tv, locale) {
  const country = locale.split(/[_-]/)[1] ?? "", local = tv.filter(channel => channel.country === country)
  return [...new Set((local.length ? local : tv).map(channel => channel.network))].join(", ")
}

// in 2d 3h, in 2h 14m, in 14m
function countdown(ms, strings) {
  const minutes = Math.max(1, Math.ceil(ms / 60000)), hours = Math.floor(minutes / 60)
  if (hours >= 24) return strings.t("countdown.days").arg(Math.floor(hours / 24)).arg(hours % 24)
  if (hours) return strings.t("countdown.hours").arg(hours).arg(minutes % 60)
  return strings.t("countdown.minutes").arg(minutes)
}

// 13:19
function clock(seconds) {
  // A hair over a second is only the arithmetic.
  const s = Math.max(0, Math.ceil(seconds - 0.001))
  return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
}

// 1st, OT, 2OT, SO.
function period(game, strings) {
  const { period: number, periodType: type, maxRegulation } = game, overtimes = number - maxRegulation
  if (type === "SO") return strings.t("period.so")
  if (type === "OT" || overtimes > 0) {
    return overtimes > 1 ? strings.t("period.otN").arg(overtimes) : strings.t("period.ot")
  }
  return strings.t("period." + Math.max(1, Math.min(number, 3)))
}

// 1st 7:30, 2OT 4:06.
function goalTime(goal, strings) { return period(goal, strings) + " " + goal.time.replace(/^0/, "") }

// Wrist shot · Saved, for one from Shots.js. goal is the one it was, or null.
function shot({ kind, type, miss }, goal, strings) {
  const came = goal ? strings.t("shots.made").arg(goal.score.join("–"))
    : kind === "goal" ? strings.t("play.goal").arg("") : kind === "shot" ? strings.t("shots.saved")
    : strings.t(miss ? "miss." + miss : "shots.missed")
  return [type && strings.t("shot." + type), came].filter(Boolean).join(" · ")
}

// A play from Plays.js, in short and the rest of it:
//   ["Faceoff won by CAR", "Aho over Malkin"]
function play(call, strings) {
  const { kind, team, who, other, what, more, mins, major, assists } = call, t = strings.t
  if (kind === "stoppage") return [t("stop." + (what || "other")), more && t("stop." + more)]
  if (kind === "game-end") return [t("play.game-end"), ""]
  if (kind.startsWith("period-")) return [t("play." + kind).arg(period(call, strings)), ""]
  const rest = {
    "faceoff": () => who && other && t("with.faceoff").arg(who).arg(other),
    "missed-shot": () => what && t("miss." + what),
    "penalty": () => [what, mins && t(major ? "major" : "minor").arg(mins)].filter(Boolean).join(" · "),
    "goal": () => [
      what !== "Goal" && what, assists.length && t("goal.assists").arg(assists.join(", ")),
      call.score && score(call.score)
    ].filter(Boolean).join(" · ")
  }[kind] ?? (() => other && t("with." + kind).arg(other))
  return [t("play." + kind).arg(kind === "faceoff" ? team : who || team), rest()]
}

// Final, Final/OT, Final/SO.
function final(game, strings) {
  return game.periodType === "REG" ? strings.t("final") : strings.t("finalExtra").arg(period(game, strings))
}

// .907, for a goalie's share of saves.
function saves(share) { return share < 0 ? "" : share.toFixed(3).replace(/^0/, "") }

// 1 assist from 500
function milestone({ kind, now, target, playoffs }, strings) {
  const left = target - now, words = strings.tn("milestone." + kind, left).arg(left).arg(target)
  return playoffs ? strings.t("milestone.playoffs").arg(words) : words
}

// CAR 4–1 TOR
function score({ away, home }) {
  return `${away.abbrev} ${away.score}–${home.score} ${home.abbrev}`
}

// Notifications draw a little markup in their text. None of ours is meant.
function withoutMarkup(text) { return String(text).replace(/[<>&]/g, "") }
