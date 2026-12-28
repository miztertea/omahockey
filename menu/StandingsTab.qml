import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../data/Teams.js" as Teams
import "controls"

// The league table by division, best first: west on the left and east on the
// right, as in the bracket.
Column {
  id: root

  required property var strings
  required property var feed

  readonly property string lockGlyph: "\u{F033E}"
  // The columns of numbers, from the left, and how wide each is.
  readonly property var stats: [
    ["played", 28], ["wins", 28], ["losses", 28], ["overtime", 33], ["points", 36],
    ["goals", 42], ["lastTen", 54], ["streak", 42]
  ]

  // As big as there's room for: 1 is for the smallest screens.
  property real grow: 1
  function space(n) { return Style.space(n * grow) }

  spacing: space(12)

  Row {
    id: conferences
    visible: root.feed.standings.length > 0
    spacing: root.space(16)
    Repeater {
      model: [["Central", "Pacific"], ["Metropolitan", "Atlantic"]]
      delegate: Column {
        required property var modelData
        width: (root.width - conferences.spacing) / 2
        spacing: root.space(16)
        Repeater { model: modelData; delegate: Division { width: parent.width } }
      }
    }
  }
  About {
    visible: root.feed.standings.some(team => team.clinched)
    horizontalAlignment: Text.AlignHCenter
    text: root.strings.t("standings.clinched").arg(root.lockGlyph)
  }
  About {
    visible: root.feed.standings.length === 0
    text: root.strings.t(root.feed.whyEmpty(root.feed.standingsAt > 0, "standings.none"))
  }

  component Division: Card {
    id: division
    required property string modelData
    height: table.height + root.space(16)

    Column {
      id: table
      x: root.space(8); y: x
      width: parent.width - 2 * x
      Item {
        width: parent.width; height: root.space(28)
        Heading {
          anchors.verticalCenter: parent.verticalCenter
          text: root.strings.t("division." + division.modelData)
          fontSize: Math.round(Style.font.body * root.grow)
        }
        Stats { dim: true; valueOf: name => root.strings.t("stat." + name) }
      }
      Repeater {
        model: root.feed.standings.filter(({ abbrev }) => Teams.find(abbrev).division === division.modelData)
        delegate: TeamRow { width: table.width }
      }
    }
  }

  component TeamRow: Rectangle {
    id: row
    required property var modelData
    readonly property bool followed: root.feed.config.teams.includes(modelData.abbrev)

    height: root.space(28)
    radius: Math.min(Style.cornerRadius, Style.space(6))
    color: followed ? Util.alpha(Commons.Color.accent, 0.2) : "transparent"
    Rectangle { visible: row.followed; width: Style.space(3); height: parent.height; color: Commons.Color.accent }
    // The first three of each are in, and the rest play for the wild cards.
    Rectangle {
      visible: row.modelData.rank === 3
      anchors.bottom: parent.bottom
      width: parent.width; height: 1
      color: Util.alpha(Commons.Color.popups.text, 0.3)
    }

    Words {
      id: rank
      anchors.verticalCenter: parent.verticalCenter
      width: root.space(20)
      horizontalAlignment: Text.AlignHCenter
      text: Commons.I18n.formatNumber(row.modelData.rank)
      muted: true
    }
    TeamBadge {
      id: badge
      anchors.left: rank.right; anchors.leftMargin: root.space(4)
      anchors.verticalCenter: parent.verticalCenter
      width: root.space(30); height: root.space(21)
      abbrev: row.modelData.abbrev
      kitFor: root.feed.kit
    }
    Words {
      anchors.left: badge.right; anchors.leftMargin: root.space(8)
      anchors.right: numbers.left
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      text: Teams.nickname(row.modelData.abbrev) + (row.modelData.clinched ? " " + root.lockGlyph : "")
      font.bold: row.followed
    }
    Stats { id: numbers; valueOf: name => root.written(name, row.modelData[name]) }
  }

  component Words: Label { font.pixelSize: Math.round(Style.font.body * root.grow) }

  // A row of the table's numbers, or of the names over them.
  component Stats: Row {
    id: line
    property bool dim: false
    required property var valueOf
    anchors.right: parent.right; anchors.rightMargin: root.space(8)
    anchors.verticalCenter: parent.verticalCenter
    Repeater {
      model: root.stats
      delegate: Label {
        required property var modelData
        readonly property bool points: modelData[0] === "points"
        width: root.space(modelData[1])
        horizontalAlignment: Text.AlignRight
        text: line.valueOf(modelData[0])
        font.pixelSize: Math.round((line.dim ? Style.font.caption : Style.font.body) * root.grow)
        font.bold: points && !line.dim
        muted: line.dim || !points
      }
    }
  }

  function written(name, value) {
    if (typeof value === "string") return value
    return (name === "goals" && value > 0 ? "+" : "") + Commons.I18n.formatNumber(value)
  }
}
