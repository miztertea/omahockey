import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../data/Schedule.js" as Schedule
import "../../lib/Format.js" as Format

// A game that's coming up: when, who, where and the channels, and its bell. A
// right click is the bell's too.
Tile {
  id: row

  required property var game            // see Schedule.js
  required property var strings
  required property var feed
  property bool narrow: false           // only when and who
  signal rung()

  readonly property string locale: Commons.I18n.formatLocale

  height: Style.space(38)
  TapHandler { acceptedButtons: Qt.RightButton; onTapped: row.rung() }
  GameBell {
    id: bell
    anchors { right: parent.right; rightMargin: Style.space(6); verticalCenter: parent.verticalCenter }
    strings: row.strings
    on: Schedule.hasBell(row.game, row.feed.config)
    onClicked: row.rung()
  }

  Lines {
    id: when
    x: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(92)
    over: Format.day(row.game.start, row.feed.now, row.strings, row.locale)
    under: Format.startTime(row.game, row.strings, row.locale)
  }
  Row {
    id: matchup
    anchors { left: when.right; verticalCenter: parent.verticalCenter }
    spacing: Style.space(8)
    Team { abbrev: row.game.away }
    Label { anchors.verticalCenter: parent.verticalCenter; text: "@"; muted: true }
    Team { abbrev: row.game.home }
  }
  Lines {
    visible: !row.narrow
    anchors {
      left: matchup.right; leftMargin: Style.space(8); right: bell.left; rightMargin: Style.space(8)
      verticalCenter: parent.verticalCenter
    }
    side: Text.AlignRight
    over: row.game.arena
    under: Format.channels(row.game.tv, row.locale)
  }

  component Team: Row {
    id: team
    property string abbrev: ""
    spacing: Style.space(8)
    TeamBadge {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(45); height: Style.space(30)
      abbrev: team.abbrev
      kitFor: row.feed.kit
    }
    Lines {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(row.narrow ? 32 : 60)
      over: team.abbrev
      under: row.narrow ? "" : row.feed.records[team.abbrev] ?? ""
    }
  }
}
