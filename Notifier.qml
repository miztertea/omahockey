import QtQuick
import Quickshell
import qs.Commons as Commons
import "data/Game.js" as Game
import "data/Teams.js" as Teams
import "lib/Bricks.js" as Bricks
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
  required property var config          // for how to lay them out

  readonly property var kinds: Object.keys(Settings.NOTIFY)

  // game: a reading, or for "soon" and "off" one from the schedule. side: whose
  // it is, or "" when it's about both. about: see moments in Game.js, or for a
  // milestone the one reached.
  function send(kind, game, side, about) {
    const { title, body, image, icon } = write(kind, game, side, about), isSaved = image.startsWith("file://")
    // Omarchy puts a letter where there's no picture, unless the title starts with
    // a mark and two spaces. Here one that can't be seen, and the body in line.
    const bare = config.noteIcon === "none", [first, second] = bare ? ["\u200B  ", "\u00A0\u00A0"] : ["", ""]
    Quickshell.execDetached(["omarchy-notification-send", "--app-name", "OmaHockey",
      first + Format.withoutMarkup(title), body && second + Format.withoutMarkup(body)]
      .concat(bare ? [] : isSaved ? ["--image", Paths.of(image)] : ["--glyph", icon || Bricks.ICONS.puck])
      .concat(["--exec", "omarchy-shell", "-q", "omahockey", "show", game.id]))
  }

  // Has an image or an icon, as the settings have it, and never an empty title.
  // The rest is for Webhooks.js: whose it is, who did it, and the score unless
  // that's on a line already.
  function write(kind, game, side, about) {
    const { team, parts } = side ? aboutTeam(kind, game, side, about) : aboutGame(kind, game, about)
    const [top, bottom] = [config.noteTop, config.noteBottom]
      .map(line => line.map(part => parts[part]).filter(Boolean).join(" · "))
    const icon = Bricks.ICONS[config.noteIcon] ?? ""
    return {
      title: top || bottom || parts.message, body: top ? bottom : "",
      team, player: parts.player ?? "",
      score: config.noteTop.concat(config.noteBottom).includes("score") ? "" : parts.score,
      icon, image: icon || config.noteIcon === "none" ? ""
        : kitFor(config.noteIcon === "mine" ? ours(game) : team).logo
    }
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
    if (kind === "soon") Object.assign(game, { state: "FUT", start: Date.now() + 15 * 60000 })
    if (kind === "start") game.away.score = game.home.score = 0
    if (kind === "off") game.state = "PPD"
    return [kind, game, side, kind === "break" ? game : about]
  }
  function writeSample(kind, teams) { return write(...sample(kind, teams)) }
  function sendSample(kind, teams) { send(...sample(kind, teams)) }

  function ours(game) {
    const away = game.away.abbrev || game.away, home = game.home.abbrev || game.home
    return isFavorite(away) ? away : home
  }
  // The teams, and with a score once there is one.
  function matchup(game) {
    return strings.t("matchup").arg(Teams.nickname(game.away.abbrev || game.away))
      .arg(Teams.nickname(game.home.abbrev || game.home))
  }
  function score(game) { return Game.isLive(game.state) || Game.isFinal(game.state) ? Format.score(game) : "" }
  function clock(game) { return Format.period(game, strings) + " " + Format.clock(game.seconds) }

  function aboutGame(kind, game, about) {
    const now = score(game)
    const words = strings.t(kind === "off" ? "notify.off." + game.state : "notify." + kind + "Body")
    const message = kind === "soon" ? words.arg(Format.timeOfDay(game.start, Commons.I18n.formatLocale))
      : kind === "period" ? words.arg(Format.period(game, strings))
      : kind === "break" ? words.arg(Format.period(about, strings)) : words
    const parts = { message, matchup: matchup(game), score: now }
    // Without a score, the teams go in its place.
    if (!now && !config.noteTop.concat(config.noteBottom).includes("matchup")) parts.score = parts.matchup
    if (kind === "fight") Object.assign(parts, { player: about, clock: clock(game) })
    return { parts, team: ours(game) }
  }

  function aboutTeam(kind, game, side, about) {
    const team = game[side].abbrev
    const message = kind === "milestone" ? strings.t("notify.milestone." + about.kind).arg(about.who).arg(about.target)
      : strings.t("notify." + kind + "Title").arg(about || Teams.nickname(team))
    return { team, parts: {
      message, matchup: matchup(game), score: score(game),
      player: kind === "goal" || kind === "against" ? Game.lastScorer(game, side) : "",
      clock: kind === "final" ? Format.final(game, strings) : clock(game)
    } }
  }
}
