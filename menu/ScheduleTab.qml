import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../lib/Format.js" as Format
import "../scorebug"
import "../scorebug/panel"
import "controls"

// Tonight as mini scorebugs, then what's coming up.
Column {
  id: root

  required property var strings
  required property var feed
  required property var board           // see Schedule.board
  property string shownId: ""           // the game on the scorebug
  property int upcomingCount: 8
  signal picked(string id)

  readonly property var teams: feed.config.teams
  readonly property string locale: Commons.I18n.formatLocale
  readonly property var coming: feed.nextGames.filter(g => !board.some(line => line.id === g.id))
  // The next one gets the big plate, unless there's a game on.
  readonly property var headline: board.length ? null : coming[0] ?? null
  readonly property var later: coming.slice(headline ? 1 : 0, upcomingCount)
  function dayOf(game) { return Format.day(game.start, feed.now, strings, locale) }

  spacing: Style.space(8)

  SystemClock { id: clock; enabled: root.visible && root.board.some(line => line.running) }

  Heading { visible: root.headline !== null; text: root.strings.t("schedule.next") }
  Loader {
    active: root.headline !== null
    visible: active
    width: root.width
    sourceComponent: Billboard {
      bug: ScoreBug {
        still: true
        unit: root.width / 640
        strings: root.strings
        kitFor: root.feed.kit
        records: root.feed.records
        now: root.feed.now
        mode: "next"
        nextGame: root.headline
        onTeamAsked: root.picked(root.headline.id)
      }
    }
  }

  Heading { visible: root.board.length > 0; text: root.strings.t("schedule.tonight") }
  Repeater {
    // A game that changes keeps its row.
    model: ScriptModel { values: root.board; objectProp: "id" }
    delegate: MiniBug {
      required property var modelData
      width: root.width
      unit: root.width / 380
      themed: true
      entry: modelData
      strings: root.strings
      kitFor: root.feed.kit
      now: clock.date.getTime()
      selected: modelData.id === root.shownId
      onClicked: root.picked(modelData.id)
    }
  }

  Repeater {
    model: root.later
    delegate: Column {
      id: row
      required property var modelData
      required property int index
      readonly property string day: root.dayOf(modelData)
      readonly property bool newDay: index === 0 || root.dayOf(root.later[index - 1]) !== day

      width: root.width
      spacing: Style.space(4)

      Heading { visible: row.newDay; topPadding: Style.space(8); text: row.day }
      Tile {
        width: parent.width; height: Style.space(42)
        onClicked: root.picked(row.modelData.id)
        Row {
          x: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(8)
          Team { abbrev: row.modelData.away }
          Label { anchors.verticalCenter: parent.verticalCenter; text: "@"; muted: true }
          Team { abbrev: row.modelData.home }
        }
        Label {
          anchors { right: parent.right; rightMargin: Style.space(12); verticalCenter: parent.verticalCenter }
          text: Format.startTime(row.modelData, root.strings, root.locale)
          muted: true
        }
      }
    }
  }

  Label {
    visible: root.board.length === 0 && root.later.length === 0
    width: parent.width
    wrapMode: Text.WordWrap
    text: root.strings.t(root.teams.length ? "schedule.none" : "schedule.noTeams")
    muted: true
  }

  component Team: Row {
    id: team
    property string abbrev: ""
    spacing: Style.space(6)
    TeamBadge {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(45); height: Style.space(30)
      abbrev: team.abbrev
      kitFor: root.feed.kit
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(36)
      text: team.abbrev
      font.bold: root.teams.includes(team.abbrev)
    }
  }
}
