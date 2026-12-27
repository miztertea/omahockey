import QtQuick
import Quickshell
import qs.Commons as Commons
import "data/Game.js" as Game
import "data/Teams.js" as Teams
import "lib/Demo.js" as Demo
import "lib/Format.js" as Format

// Desktop notifications, under our own name so that Omarchy's do not disturb
// and the rest of its settings apply. A click brings the game up.
QtObject {
  id: notifier

  required property var strings
  required property var kitFor
  required property var isFavorite

  readonly property var kinds: ["soon", "start", "goal", "against", "overtime", "final"]

  // game: a reading, or for "soon" one from the schedule. side: who scored or
  // won, or "" when it's about both.
  function send(kind, game, side) {
    const { title, body, image } = write(kind, game, side)
    Quickshell.execDetached(["omarchy-notification-send", "--app-name", "OmaHockey",
      Format.withoutMarkup(title), Format.withoutMarkup(body)]
      .concat(image.startsWith("file://") ? ["--image", decodeURIComponent(image.replace("file://", ""))] : [])
      .concat(["--exec", "omarchy-shell", "-q", "omahockey", "show", game.id]))
  }

  function write(kind, game, side) {
    const { title, body, team } = side ? aboutTeam(kind, game, side) : aboutGame(kind, game)
    return { title, body, image: kitFor(team).logo }
  }

  // Made up, with these teams.
  function sample(kind, teams) {
    const game = Demo.sample(teams, { final: "won", overtime: "ot" }[kind] || "live")
    if (kind === "soon") game.start = Date.now() + 15 * 60000
    return [kind, game, { goal: "home", against: "away", final: "home" }[kind] || ""]
  }
  function writeSample(kind, teams) { return write(...sample(kind, teams)) }
  function sendSample(kind, teams) { send(...sample(kind, teams)) }

  function aboutGame(kind, game) {
    const away = game.away.abbrev || game.away, home = game.home.abbrev || game.home
    return {
      title: strings.t("matchup").arg(Teams.nickname(away)).arg(Teams.nickname(home)),
      body: kind === "start" ? strings.t("notify.startBody")
        : kind === "overtime" ? strings.t("notify.overtimeBody").arg(Format.score(game))
        : strings.t("notify.soonBody").arg(Format.timeOfDay(game.start, Commons.I18n.formatLocale)),
      team: isFavorite(away) ? away : home
    }
  }

  function aboutTeam(kind, game, side) {
    const team = game[side].abbrev, score = Format.score(game)
    const moment = Format.period(game, strings) + " " + Format.clock(game.seconds)
    const parts = kind === "final" ? [Format.final(game, strings), score] : [Game.lastScorer(game, side), score, moment]
    return {
      title: strings.t("notify." + kind + "Title").arg(Teams.nickname(team)),
      body: parts.filter(Boolean).join(" · "),
      team
    }
  }
}
