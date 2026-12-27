import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../data/Game.js" as Game
import "../data/Schedule.js" as Schedule
import "../data/Teams.js" as Teams
import "../lib"
import "../lib/Format.js" as Format
import "../scorebug"
import "../scorebug/panel"
import "controls"

// What your teams have coming, the next one as big as it is on TV, beside how
// they did lately and what the rest of the league is up to.
Row {
  id: root

  required property var strings
  required property var feed
  required property var board           // see Schedule.board
  property string shownId: ""           // the game on the scorebug
  signal picked(string id)

  readonly property var teams: feed.config.teams
  readonly property string locale: Commons.I18n.formatLocale
  readonly property var tonight: board.filter(line => !Game.isFinal(line.state))
  readonly property var coming: feed.nextGames.filter(game => !board.some(line => line.id === game.id))
  // On the big plate: the first of tonight's, or the next one.
  readonly property var headline: tonight[0] ?? coming[0] ?? null
  readonly property var later: coming.slice(tonight.length ? 0 : 1, Math.max(3, 7 - tonight.length))
  readonly property var results: feed.results.slice(0, 4)
  readonly property bool sideShown: results.length > 0 || feed.leagueGames.length > 0

  function dayOf(game) { return Format.day(game.start, feed.now, strings, locale) }

  spacing: Style.space(16)

  SystemClock {
    id: clock
    enabled: root.visible && root.board.concat(root.feed.leagueGames).some(({ state }) => Game.isLive(state))
  }

  Column {
    id: ours
    width: root.sideShown ? Math.round((root.width - root.spacing) * 0.62) : root.width
    spacing: Style.space(12)

    Loader {
      active: root.headline !== null
      visible: active
      width: parent.width
      sourceComponent: Headline {}
    }
    Section {
      visible: root.tonight.length > 1
      title: root.strings.t("schedule.tonight")
      Repeater {
        // A game that changes keeps its row.
        model: ScriptModel { values: root.tonight.slice(1); objectProp: "id" }
        delegate: Mini { entry: modelData; onClicked: root.picked(modelData.id) }
      }
    }
    Section {
      visible: root.later.length > 0
      title: root.strings.t("schedule.coming")
      Column {
        width: parent.width
        spacing: Style.space(6)
        Repeater { model: root.later; delegate: Coming { width: parent.width } }
      }
    }
    Label {
      visible: root.headline === null
      width: parent.width
      wrapMode: Text.WordWrap
      text: root.strings.t(root.teams.length ? "schedule.none" : "schedule.noTeams")
      muted: true
    }
  }

  Column {
    visible: root.sideShown
    width: root.width - root.spacing - ours.width
    spacing: Style.space(12)

    Section {
      visible: root.results.length > 0
      title: root.strings.t("schedule.results")
      Column {
        width: parent.width
        spacing: Style.space(6)
        Repeater { model: root.results; delegate: Result { width: parent.width } }
      }
    }
    Section {
      visible: root.feed.leagueGames.length > 0
      title: root.strings.t("schedule.around")
      Column {
        width: parent.width
        spacing: Style.space(6)
        Repeater {
          model: ScriptModel {
            values: root.feed.leagueGames
              .map(game => Schedule.line(game, root.feed.readings[game.id] ?? root.feed.others[game.id]))
            objectProp: "id"
          }
          delegate: Mini { entry: modelData; onClicked: root.picked(modelData.id) }
        }
      }
    }
  }

  // ---- Parts ---------------------------------------------------------------

  component Mini: MiniBug {
    required property var modelData
    width: parent.width
    unit: width / 380
    themed: true
    strings: root.strings
    kitFor: root.feed.kit
    now: clock.date.getTime()
    selected: modelData.id === root.shownId
  }

  // The matchup, and under it how both are doing, where it is and who has it.
  component Headline: Column {
    id: big
    readonly property var game: root.headline
    // From the board, so with a score.
    readonly property bool isTonight: root.tonight.length > 0
    readonly property string away: isTonight ? game.away.abbrev : game.away
    readonly property string home: isTonight ? game.home.abbrev : game.home

    Billboard {
      bug: ScoreBug {
        still: true
        unit: big.width / 640
        strings: root.strings
        kitFor: root.feed.kit
        records: root.feed.records
        now: root.feed.now
        mode: big.isTonight ? "game" : "next"
        game: big.isTonight ? big.game : null
        nextGame: big.game
        clockSeconds: big.isTonight ? Schedule.secondsLeft(big.game, clock.date.getTime()) : 0
      }
      ClickArea { onClicked: root.picked(big.game.id) }
    }
    Card {
      width: parent.width; height: Style.space(52)
      Standing { anchors.left: parent.left; abbrev: big.away }
      Lines {
        anchors.centerIn: parent
        width: parent.width - Style.space(330)
        side: Text.AlignHCenter
        over: big.game.arena ?? ""
        under: Format.channels(big.game.tv ?? [], root.locale)
      }
      Standing { anchors.right: parent.right; abbrev: big.home; side: Text.AlignRight }
    }
  }

  // Two lines, the first one louder.
  component Lines: Column {
    id: lines
    property string over: ""
    property string under: ""
    property int side: Text.AlignLeft
    spacing: Style.space(1)
    Label {
      width: parent.width; elide: Text.ElideRight; horizontalAlignment: lines.side
      text: lines.over
      font.bold: true
    }
    Label {
      visible: text !== ""
      width: parent.width; elide: Text.ElideRight; horizontalAlignment: lines.side
      text: lines.under
      font.pixelSize: Style.font.bodySmall
      muted: true
    }
  }

  // Where a team is in its division, and how it's been going.
  component Standing: Lines {
    property string abbrev: ""
    readonly property var row: root.feed.standings.find(team => team.abbrev === abbrev) ?? null
    anchors { margins: Style.space(14); verticalCenter: parent.verticalCenter }
    width: Style.space(145)
    over: row ? "#" + row.rank + " " + root.strings.t("division." + Teams.find(abbrev).division) : ""
    under: row?.lastTen ? root.strings.t("schedule.lastTen").arg(row.lastTen) : ""
  }

  component Coming: Tile {
    id: row
    required property var modelData
    height: Style.space(48)
    onClicked: root.picked(modelData.id)

    Lines {
      id: when
      x: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(92)
      over: root.dayOf(row.modelData)
      under: Format.startTime(row.modelData, root.strings, root.locale)
    }
    Row {
      id: matchup
      anchors { left: when.right; verticalCenter: parent.verticalCenter }
      spacing: Style.space(8)
      Team { abbrev: row.modelData.away }
      Label { anchors.verticalCenter: parent.verticalCenter; text: "@"; muted: true }
      Team { abbrev: row.modelData.home }
    }
    Lines {
      anchors {
        left: matchup.right; leftMargin: Style.space(8); right: parent.right; rightMargin: Style.space(12)
        verticalCenter: parent.verticalCenter
      }
      side: Text.AlignRight
      over: row.modelData.arena
      under: Format.channels(row.modelData.tv, root.locale)
    }
  }

  component Team: Row {
    id: team
    property string abbrev: ""
    spacing: Style.space(8)
    Badge { abbrev: team.abbrev }
    Lines {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(60)
      over: team.abbrev
      under: root.feed.records[team.abbrev] ?? ""
    }
  }

  component Badge: TeamBadge {
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(51); height: Style.space(34)
    kitFor: root.feed.kit
  }

  // How it went, from your own team's side.
  component Result: Tile {
    id: result
    required property var modelData
    readonly property var game: modelData
    readonly property bool atHome: root.teams.find(abbrev => abbrev === game.home || abbrev === game.away) === game.home
    readonly property int scored: atHome ? game.homeScore : game.awayScore
    readonly property int against: atHome ? game.awayScore : game.homeScore
    readonly property bool won: scored > against
    height: Style.space(42)
    onClicked: root.picked(game.id)

    Rectangle {
      width: Style.space(34); height: parent.height
      color: Util.alpha(result.won ? Commons.Color.accent : Commons.Color.popups.text, result.won ? 0.3 : 0.08)
      Label {
        anchors.centerIn: parent
        text: root.strings.t(result.won ? "stat.wins" : result.game.extra ? "stat.overtime" : "stat.losses")
        font.bold: true
      }
    }
    Row {
      x: Style.space(42)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(8)
      Badge { abbrev: result.atHome ? result.game.home : result.game.away }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(44)
        horizontalAlignment: Text.AlignHCenter
        text: result.scored + "–" + result.against
        font { pixelSize: Style.font.title; bold: true }
      }
      Badge { abbrev: result.atHome ? result.game.away : result.game.home }
    }
    Lines {
      anchors { right: parent.right; rightMargin: Style.space(12); verticalCenter: parent.verticalCenter }
      width: Style.space(84)
      side: Text.AlignRight
      over: root.dayOf(result.game)
      under: result.game.extra ? root.strings.t("finalExtra").arg(result.game.extra) : ""
    }
  }
}
