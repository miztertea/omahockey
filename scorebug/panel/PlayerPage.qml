import QtQuick
import qs.Commons as Commons
import "../../lib/Format.js" as Format
import "../parts"

// All about a player: this season and all of them, the last five games, how
// they compare on the ice, and where they came from.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  readonly property var player: bug.almanac?.player
  readonly property bool miles: Qt.locale(bug.locale).measurementSystem !== Locale.MetricSystem

  function build({ inches, centimeters, pounds, kilograms }) {
    if (!inches || !pounds) return ""
    return miles ? strings.t("player.sizeImperial").arg(Math.floor(inches / 12)).arg(inches % 12).arg(pounds)
      : strings.t("player.sizeMetric").arg(centimeters).arg(kilograms)
  }
  // Birthdays by the calendar, wherever this is.
  function age(born) {
    const [year, month, day] = born.split("-").map(Number), today = new Date(bug.now)
    const had = today.getMonth() + 1 > month || (today.getMonth() + 1 === month && today.getDate() >= day)
    return today.getFullYear() - year - (had ? 0 : 1)
  }
  function draft({ year, round, overall, team }) {
    return strings.t("player.drafted").arg(year).arg(round).arg(overall).arg(team)
  }
  function cell(line, column) {
    const value = line[column]
    return column === "average" ? value.toFixed(2) : column === "saved" ? Format.saves(value)
      : column === "plusMinus" && value > 0 ? "+" + value : Commons.I18n.formatNumber(value, 0)
  }
  readonly property var milestone: player
    ? (bug.almanac.milestones ?? []).filter(m => m.player === player.id)
      .sort((a, b) => (a.target - a.now) / a.target - (b.target - b.now) / b.target)[0]
    : undefined

  spacing: bug.px(8)

  Loader {
    active: !!page.player
    visible: active
    width: parent.width
    sourceComponent: Column {
      spacing: page.spacing
      Hero {
        bug: page.bug
        team: page.player.team; photo: page.player.photo
        over: [
          page.player.number && "#" + page.player.number,
          page.player.position && page.strings.t("position." + page.player.position), page.player.team
        ].filter(Boolean).join(" · ")
        title: [page.player.first, page.player.who].join(" ")
        under: [page.player.born && page.strings.t("player.age").arg(page.age(page.player.born)),
          page.build(page.player), page.player.from].filter(Boolean).join(" · ")
      }
      Column {
        width: parent.width
        spacing: page.bug.px(4)
        Cells {
          values: page.player.columns.map(column => page.strings.t("column." + column))
          size: 17
          tint: "#9A9A9A"
        }
        Repeater {
          model: page.player.lines
          delegate: Rectangle {
            id: line
            required property var modelData
            required property int index
            width: parent.width; height: page.bug.px(index ? 32 : 42)
            radius: page.bug.px(6)
            color: Qt.rgba(1, 1, 1, index ? 0.06 : 0.12)
            Cells {
              label: page.strings.t("player." + line.modelData.key)
              values: page.player.columns.map(column => page.cell(line.modelData, column))
              size: line.index ? 21 : 29
              tint: "#FFFFFF"
            }
          }
        }
      }
      Heading { bug: page.bug; visible: page.player.recent.length > 0; text: page.strings.t("player.recent") }
      Row {
        id: recent
        width: parent.width
        spacing: page.bug.px(8)
        Repeater {
          model: page.player.recent
          delegate: Recent { width: (recent.width - 4 * recent.spacing) / 5 }
        }
      }
      Heading {
        bug: page.bug
        visible: page.player.tracked.length > 0
        text: page.strings.t(page.player.isGoalie ? "tracked.goalies" : "tracked.skaters")
      }
      Meters {
        bug: page.bug
        stats: page.player.tracked
        noteFor: ({ part }) => page.strings.t("tracked.ahead").arg(Math.round(part * 100))
        partFor: ({ part }) => part
      }
      Note {
        label: page.strings.t("player.next")
        text: page.milestone ? Format.milestone(page.milestone, page.strings) : ""
      }
      Note { label: page.strings.t("player.draft"); text: page.player.draft ? page.draft(page.player.draft) : "" }
      Note {
        label: page.strings.t("player.awards")
        text: page.player.awards.map(({ name, times }) => times > 1 ? `${name} ×${times}` : name).join(", ")
        lines: 3
      }
    }
  }
  BugText {
    bug: page.bug
    visible: !page.player
    text: page.strings.t("panel.loading")
    size: 20
    bold: false
    color: "#9A9A9A"
  }

  component Note: Plate { bug: page.bug; width: page.width; visible: text !== "" }

  // A row of the numbers, with what it's of on the left.
  component Cells: Item {
    id: cells
    property string label: ""
    property var values: []
    property real size: 21
    property color tint
    readonly property real cellW: page.bug.px(88)
    width: page.width; height: parent.height > 0 && label ? parent.height : page.bug.px(18)
    BugText {
      bug: page.bug
      x: page.bug.px(12)
      anchors.verticalCenter: parent.verticalCenter
      text: cells.label
      size: 20
      color: page.bug.gold
    }
    Row {
      anchors { right: parent.right; rightMargin: page.bug.px(6); verticalCenter: parent.verticalCenter }
      Repeater {
        model: cells.values
        delegate: BugText {
          required property string modelData
          bug: page.bug
          width: cells.cellW
          horizontalAlignment: Text.AlignHCenter
          text: modelData
          size: cells.size
          color: cells.tint
        }
      }
    }
  }

  component Line: BugText {
    bug: page.bug
    anchors.horizontalCenter: parent.horizontalCenter
    maxWidth: parent.parent.width - page.bug.px(10)
  }
  component Recent: Rectangle {
    id: game
    required property var modelData
    readonly property var lines: page.player.isGoalie ? [
      page.strings.t("stats.saves").arg(modelData.saves).arg(modelData.shots),
      modelData.decision ? page.strings.t("decision." + modelData.decision) : modelData.time
    ] : [
      page.strings.t("recap.points").arg(modelData.goals).arg(modelData.assists),
      page.strings.tn("stats.shots", modelData.shots).arg(modelData.shots)
    ]
    height: page.bug.px(76)
    radius: page.bug.px(6)
    color: Qt.rgba(1, 1, 1, 0.06)
    Column {
      anchors.centerIn: parent
      Line {
        text: page.strings.t(game.modelData.home ? "vs" : "at").arg(game.modelData.opponent)
        size: 18
        color: page.bug.gold
      }
      Line { text: game.lines[0]; size: 21; color: "#FFFFFF" }
      Line { text: game.lines[1]; size: 17; bold: false; color: "#9A9A9A" }
    }
  }
}
