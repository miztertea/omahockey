import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../lib/Format.js" as Format
import "../scorebug"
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
  readonly property var later: feed.nextGames.filter(g => !board.some(line => line.id === g.id)).slice(0, upcomingCount)
  function dayOf(game) { return Format.day(game.start, feed.now, strings, locale) }

  spacing: Style.space(10)

  Timer {
    id: clock
    property real now: Date.now()
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: root.visible && root.board.some(line => line.running)
    onTriggered: now = Date.now()
  }

  Heading { visible: root.board.length > 0; text: root.strings.t("schedule.tonight") }
  Repeater {
    model: root.board
    delegate: MiniBug {
      required property var modelData
      width: root.width
      unit: root.width / 380
      themed: true
      entry: modelData
      strings: root.strings
      logoFor: root.feed.logo
      now: clock.now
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

      Divider { visible: row.newDay && (row.index > 0 || root.board.length > 0) }
      Heading { visible: row.newDay; text: row.day }
      Item {
        width: parent.width; height: Style.space(28)
        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(8)
          Team { abbrev: row.modelData.away }
          Label { anchors.verticalCenter: parent.verticalCenter; text: "@"; opacity: 0.6 }
          Team { abbrev: row.modelData.home }
        }
        Label {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: Format.startTime(row.modelData, root.strings, root.locale)
          opacity: 0.75
        }
      }
    }
  }

  Label {
    visible: root.board.length === 0 && root.later.length === 0
    width: parent.width
    wrapMode: Text.WordWrap
    text: root.strings.t(root.teams.length ? "schedule.none" : "schedule.noTeams")
    opacity: 0.75
  }

  component Team: Row {
    id: team
    property string abbrev: ""
    spacing: Style.space(6)
    TeamBadge {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(33); height: Style.space(22)
      abbrev: team.abbrev
      logoFor: root.feed.logo
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(36)
      text: team.abbrev
      font.bold: root.teams.includes(team.abbrev)
    }
  }
}
