import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../data/Game.js" as Game
import "../../data/Schedule.js" as Schedule
import "../../data/Teams.js" as Teams
import "../../lib"
import "../../lib/Format.js" as Format
import "../controls"

// A day of the calendar: painted in the colors of the team that plays, with
// who, and when or how it went. Or how many games there are.
Tile {
  id: day

  required property real ms
  required property var strings
  required property var feed
  required property var matching        // the games asked for
  required property int others          // and how many more there are
  required property var ours            // the teams it's told for, the first one first
  property bool counted: false          // there are too many to pick one
  property var playing: []              // then the teams to name, if there's room for them
  property bool isToday: false

  readonly property string locale: Commons.I18n.formatLocale
  readonly property var popup: Commons.Color.popups
  // The most important one, which with one team is the only one.
  readonly property var game: counted ? null
    : matching.slice().sort((a, b) => Schedule.rank(a, feed.config) - Schedule.rank(b, feed.config))[0] ?? null
  readonly property string team: !game ? "" : ours.find(abbrev => [game.away, game.home].includes(abbrev)) ?? ""
  readonly property bool atHome: !!game && team !== game.away
  readonly property var kit: game ? feed.kit(atHome ? game.home : game.away) : null

  readonly property color ink: Teams.textOn(kit ? kit.primary : "")

  readonly property string who: !game ? "" : !team ? strings.t("matchup").arg(game.away).arg(game.home)
    : strings.t(atHome ? "vs" : "at").arg(atHome ? game.away : game.home)
  readonly property string when: {
    if (!game) return ""
    if (Game.isLive(game.state)) return strings.t("live")
    if (!Game.isFinal(game.state)) return Format.startTime(game, strings, locale)
    const { awayScore, homeScore, extra } = game
    if (!team) return awayScore + "–" + homeScore
    const [scored, against] = atHome ? [homeScore, awayScore] : [awayScore, homeScore]
    const result = scored > against ? "stat.wins" : extra ? "stat.overtime" : "stat.losses"
    return strings.t(result) + " " + scored + "–" + against
  }

  clip: true

  // Down into the theme, where the words are.
  Rectangle {
    id: coat
    visible: day.kit !== null
    anchors { fill: parent; margins: day.on ? Style.space(3) : 1 }
    radius: Math.max(0, day.radius - anchors.margins)
    // Fainter for one with its bell off, and for what's been.
    opacity: !day.game || Game.isFinal(day.game.state) ? 0.75 : Schedule.hasBell(day.game, day.feed.config) ? 1 : 0.6
    readonly property color paint: day.kit ? day.kit.primary : "transparent"
    readonly property color ground: Qt.alpha(day.popup.background, 1)
    gradient: Gradient {
      GradientStop { position: 0; color: coat.paint }
      GradientStop { position: 0.35; color: Util.mix(coat.paint, coat.ground, 0.2) }
      GradientStop { position: 0.75; color: Util.mix(coat.paint, coat.ground, 0.8) }
      GradientStop { position: 1; color: Util.mix(coat.paint, coat.ground, 0.92) }
    }
  }
  Logo {
    visible: day.kit !== null
    anchors.horizontalCenter: parent.horizontalCenter
    y: Style.space(2)
    height: parent.height - words.height - Style.space(4); width: height * 1.5
    source: day.kit?.logo ?? ""
  }

  Label {
    x: Style.space(7); y: Style.space(4)
    text: Commons.I18n.formatNumber(new Date(day.ms).getDate())
    color: day.kit ? day.ink : day.isToday ? Commons.Color.accent : day.popup.text
    font { bold: true; underline: day.isToday }
  }
  // How many more of those there are.
  Label {
    visible: day.kit !== null && day.matching.length > 1
    anchors { right: parent.right; rightMargin: Style.space(7) }
    y: Style.space(4)
    text: "+" + Commons.I18n.formatNumber(day.matching.length - 1)
    color: day.ink
    font { pixelSize: Style.font.bodySmall; bold: true }
  }

  Column {
    id: words
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: Style.space(4) }
    component Line: Label {
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      font.pixelSize: Style.font.bodySmall
    }
    Line { visible: day.kit !== null; text: day.who; font.bold: true }
    Line { visible: day.kit !== null; text: day.when }
  }

  // Nobody to paint it for: the more games, the brighter.
  readonly property int count: counted ? matching.length : others
  Rectangle {
    visible: day.counted && day.count > 0
    anchors { fill: parent; margins: 1 }
    radius: day.radius
    color: Util.alpha(Commons.Color.accent, 0.05 + 0.4 * Math.min(1, day.count / 14))
  }
  Grid {
    anchors.horizontalCenter: parent.horizontalCenter
    y: Style.space(23)
    columns: 4
    Repeater {
      model: day.playing
      delegate: Item {
        id: spot
        required property string modelData
        width: (day.width - Style.space(6)) / 4; height: (day.height - Style.space(43)) / 2
        // They have a margin of their own.
        Logo {
          anchors.centerIn: parent
          width: parent.width * 1.45; height: parent.height * 1.45
          source: day.feed.kit(spot.modelData).logo
        }
      }
    }
  }
  Label {
    visible: day.kit === null && day.count > 0
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Style.space(5) }
    text: day.strings.tn("calendar.games", day.count).arg(Commons.I18n.formatNumber(day.count))
    font { pixelSize: Style.font.bodySmall; bold: day.counted }
    muted: !day.counted
  }
}
