import QtQuick
import qs.Commons
import qs.Commons as Commons
import "League.js" as League

// The card's first tab: tonight as mini scorebugs, then what's coming up.
Column {
  id: root

  property var strings: null
  property var feed: null
  property var board: []
  property string shownId: ""
  property int upcomingCount: 8
  signal picked(string id)

  spacing: Style.space(6)

  readonly property var teams: feed ? feed.config.teams : []
  // Not the ones already on the board.
  readonly property var later: {
    if (!feed) return []
    var on = {}
    board.forEach(function(m) { on[m.id] = true })
    return feed.nextGames.filter(function(g) { return !on[g.id] }).slice(0, upcomingCount)
  }

  function dayLabel(ms) {
    var d = new Date(ms), now = new Date(feed ? feed.now : Date.now())
    var days = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate())
      - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 86400000)
    if (days === 0) return strings.t("today")
    if (days === 1) return strings.t("tomorrow")
    return d.toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), "ddd MMM d")
  }

  Timer { id: clock; property real now: Date.now(); interval: 1000; repeat: true; triggeredOnStart: true
    running: root.visible && root.board.some(function(m) { return m.running }); onTriggered: now = Date.now() }

  Label { visible: root.board.length > 0; text: root.strings.t("games.tonight"); font.bold: true }
  Repeater {
    model: root.board
    delegate: MiniBug {
      required property var modelData
      width: root.width
      unit: root.width / 380
      entry: modelData
      strings: root.strings
      logoFor: function(abbrev) { return root.feed.logo(abbrev) }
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
      readonly property string day: root.dayLabel(modelData.start)
      readonly property bool newDay: index === 0 || !root.later[index - 1] || root.dayLabel(root.later[index - 1].start) !== day
      width: root.width
      spacing: Style.space(4)
      Item { visible: row.newDay && (row.index > 0 || root.board.length > 0); width: 1; height: Style.space(4) }
      Label { visible: row.newDay; text: row.day; font.bold: true }
      Item {
        width: parent.width
        height: Style.space(24)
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
          opacity: 0.75
          text: row.modelData.tbd ? root.strings.t("tbd")
            : new Date(row.modelData.start).toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), Locale.ShortFormat)
        }
      }
    }
  }

  Label {
    visible: root.board.length === 0 && root.later.length === 0
    width: parent.width
    wrapMode: Text.WordWrap
    opacity: 0.75
    text: root.strings.t(root.teams.length ? "games.none" : "games.noTeams")
  }

  component Team: Row {
    property string abbrev: ""
    spacing: Style.space(6)
    Image {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(33); height: Style.space(22)
      sourceSize.width: width * 2; sourceSize.height: height * 2
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      source: root.feed && parent.abbrev ? root.feed.logo(parent.abbrev) : ""
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(36)
      text: parent.abbrev
      font.bold: root.teams.indexOf(parent.abbrev) >= 0
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
}
