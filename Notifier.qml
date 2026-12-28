import QtQuick
import Quickshell
import qs.Commons as Commons
import "data/Game.js" as Game
import "data/Teams.js" as Teams
import "lib/Demo.js" as Demo
import "lib/Format.js" as Format
import "lib/Paths.js" as Paths
import "lib/Settings.js" as Settings

// Desktop notifications, under our own name so that Omarchy's do not disturb
// and the rest of its settings apply. A click brings the game up.
QtObject {
  id: notifier

  required property var strings
  required property var kitFor
  required property var isFavorite

  readonly property var kinds: Object.keys(Settings.NOTIFY)

  // game: a reading, or for "soon" and "off" one from the schedule. side: whose
  // it is, or "" when it's about both. about: see moments in Game.js, or for a
  // milestone the one reached.
  function send(kind, game, side, about) {
    const { title, body, image } = write(kind, game, side, about)
    Quickshell.execDetached(["omarchy-notification-send", "--app-name", "OmaHockey",
      Format.withoutMarkup(title), Format.withoutMarkup(body)]
      .concat(image.startsWith("file://") ? ["--image", Paths.of(image)] : [])
      .concat(["--exec", "omarchy-shell", "-q", "omahockey", "show", game.id]))
  }

  function write(kind, game, side, about) {
    const { title, body, team } = side ? aboutTeam(kind, game, side, about) : aboutGame(kind, game, about)
    return { title, body, image: kitFor(team).logo }
  }

  // Made up, with these teams.
  function sample(kind, teams) {
    const [name, side = "", about = ""] = {
      goal: ["live", "home"], against: ["live", "away"], final: ["won", "home"], overtime: ["ot"], shootout: ["so"],
      powerPlay: ["pp", "home"], kill: ["pk", "home"], pulled: ["en", "away"],
      hatTrick: ["live", "home", "Smith"], fight: ["live", "", "Smith – Miller"],
      milestone: ["live", "home", { who: "Smith", kind: "goals", target: 200 }]
    }[kind] ?? ["live"]
    const game = Demo.sample(teams, name)
    if (kind === "soon") game.start = Date.now() + 15 * 60000
    if (kind === "off") game.state = "PPD"
    return [kind, game, side, kind === "break" ? game : about]
  }
  function writeSample(kind, teams) { return write(...sample(kind, teams)) }
  function sendSample(kind, teams) { send(...sample(kind, teams)) }

  function moment(game) { return Format.period(game, strings) + " " + Format.clock(game.seconds) }

  function aboutGame(kind, game, about) {
    const away = game.away.abbrev || game.away, home = game.home.abbrev || game.home
    const say = (...args) => args.reduce((text, arg) => text.arg(arg), strings.t("notify." + kind + "Body"))
    const body = {
      soon: () => say(Format.timeOfDay(game.start, Commons.I18n.formatLocale)),
      period: () => say(Format.period(game, strings), Format.score(game)),
      break: () => say(Format.period(about, strings), Format.score(game)),
      overtime: () => say(Format.score(game)),
      shootout: () => say(Format.score(game)),
      fight: () => say(about, moment(game)),
      off: () => strings.t("notify.off." + game.state)
    }[kind] ?? (() => say())
    return {
      title: strings.t("matchup").arg(Teams.nickname(away)).arg(Teams.nickname(home)),
      body: body(),
      team: isFavorite(away) ? away : home
    }
  }

  function aboutTeam(kind, game, side, about) {
    const team = game[side].abbrev, score = Format.score(game), isGoal = kind === "goal" || kind === "against"
    const parts = kind === "final" ? [Format.final(game, strings), score]
      : [isGoal ? Game.lastScorer(game, side) : "", score, moment(game)]
    const title = kind === "milestone" ? strings.t("notify.milestone." + about.kind).arg(about.who).arg(about.target)
      : strings.t("notify." + kind + "Title").arg(about || Teams.nickname(team))
    return { title, body: parts.filter(Boolean).join(" · "), team }
  }
}
