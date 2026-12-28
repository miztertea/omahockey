import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/BarLine.js" as BarLine
import "../../lib/Bricks.js" as Bricks
import "../../lib/Demo.js" as Demo
import "../../lib/Format.js" as Format
import "../../lib/Settings.js" as Settings
import "../controls"

// What the bar shows, piece by piece, and where along it. The line on top is
// how it will look.
SettingsPage {
  id: root
  name: "bar"
  fresh: standard(["barNext", "barLive", "barFinal"])
  displaced: target !== "center"
  onRestored: sendTo("center")

  property bool vertical: false         // the bar is down a side of the screen
  property string section: ""           // the part of the bar it's in
  property string target: section       // where it was just sent; the bar follows in a moment
  signal moved(string section)
  function sendTo(place) {
    if (place === target) return
    gliding.restart()
    target = place
    moved(place)
  }

  property bool live: feed.current !== null
  readonly property string locale: Commons.I18n.formatLocale

  // The next game and one that's on, as told from the top team's side.
  readonly property var mine: config.teams.slice(0, 1)
  readonly property var liveGame: Object.assign(Demo.sample(mine), {
    situation: { side: "home", kind: "PP", abbrev: mine[0] ?? "CAR", strength: "5v4", seconds: 83 },
    arena: nextGame.arena, tv: nextGame.tv
  })
  readonly property var nextGame: feed.nextGames.find(game => [game.away, game.home].includes(mine[0]))
    ?? { away: "TOR", home: mine[0] ?? "CAR", start: feed.now + 5 * 3600000, tbd: false }
  readonly property string which: live ? "barLive" : "barNext"
  readonly property var game: live ? liveGame : nextGame
  readonly property var about: ({
    teams: mine, now: feed.now, others: 2, table: feed.standings, last: feed.results[0] ?? null, strings, locale
  })
  readonly property var pieces: BarLine.pieces(config[which], game, about)

  Section {
    title: root.strings.t("bar.look")
    Segments {
      width: parent.width
      stretch: true
      options: ["next", "live"].map(value => ({ value, label: root.strings.t("barState." + value) }))
      value: root.live ? "live" : "next"
      onPicked: value => root.live = value === "live"
    }
    Preview { visible: !root.vertical; width: parent.width }
    About { visible: root.vertical; text: root.strings.t("bar.vertical") }
    BrickBox { page: root; which: root.which; game: root.game; about: root.about }
    Steps {
      page: root; key: "barFinal"; values: Settings.BAR_FINAL
      labelOf: minutes => root.timeOrOff(minutes * 60)
    }
  }

  Section {
    title: root.strings.t("bar.place")
    Segments {
      width: parent.width; height: Style.space(40)
      stretch: true
      options: Settings.BAR_SECTIONS.map(value =>
        ({ value, label: root.strings.t((root.vertical ? "sideSection." : "section.") + value) }))
      value: root.target
      onPicked: value => root.sendTo(value)
    }
  }

  // The user's bar, with the line where it goes.
  component Preview: Stage {
    id: screen
    readonly property string place: root.target
    readonly property real gap: Style.space(10)
    height: Style.space(96)
    Rectangle {
      id: strip
      width: parent.width; height: Style.space(34)
      color: Commons.Color.bar.background
      Label {
        id: time
        // In the middle, or as near as there's room for.
        readonly property real middle: (parent.width - width) / 2
        visible: screen.place !== "center"
        anchors.verticalCenter: parent.verticalCenter
        x: ["left", "centerBegin"].includes(screen.place) ? Math.max(middle, line.x + line.width + screen.gap)
          : Math.min(middle, line.x - width - screen.gap)
        text: Format.timeOfDay(root.feed.now, root.locale)
        color: Commons.Color.bar.text
        muted: true
      }
      BrickLine {
        id: line
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(screen.gap, Math.min(parent.width - width - screen.gap, {
          left: 0, centerBegin: time.middle - width - screen.gap, center: (parent.width - width) / 2,
          centerEnd: time.middle + time.width + screen.gap, tray: parent.width - width - Style.space(70)
        }[screen.place] ?? parent.width))
        Behavior on x { enabled: gliding.running; EaseOut { ms: 260 } }
        // Something always shows, or there'd be nothing to click.
        pieces: root.pieces.length ? root.pieces : [{ icon: Bricks.ICONS.puck }]; feed: root.feed
      }
    }
  }
  Timer { id: gliding; interval: 400 }
}
