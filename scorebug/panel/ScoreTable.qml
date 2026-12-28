import QtQuick
import qs.Commons as Commons
import "../../data/Linescore.js" as Linescore
import "../../data/Teams.js" as Teams
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// Goals and shots by period, a bar in its colors for each team. A click on one
// opens its page.
Column {
  id: board

  required property var bug
  required property var game
  readonly property var table: Linescore.table(game)
  readonly property real nameW: bug.px(196)
  readonly property real lineH: bug.px(42)
  readonly property real totalW: bug.px(52)
  readonly property real gap: bug.px(10)
  readonly property real cellW: Math.min(bug.px(52),
    (width - nameW - 2 * totalW - 2 * gap) / (2 * table.periods.length))
  readonly property real blockW: table.periods.length * cellW + totalW

  spacing: bug.px(3)

  component Cell: BugText {
    bug: board.bug
    width: board.cellW; height: parent.height
    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
    maxWidth: width - board.bug.px(4)
  }

  Item {
    width: parent.width; height: board.bug.px(22)
    component Names: Row {
      id: names
      required property string total
      height: parent.height
      Repeater {
        model: board.table.periods
        delegate: Cell {
          required property var modelData
          // The one that's on.
          readonly property bool now: board.bug.live && modelData.period === board.game.period
          text: Format.period(modelData, board.bug.strings)
          size: 17
          color: now ? board.bug.gold : "#B0B0B0"
        }
      }
      Cell { width: board.totalW; text: names.total; size: 17; color: "#FFFFFF" }
    }
    Names { x: board.width - 2 * board.blockW - board.gap; total: board.bug.strings.t("linescore.total") }
    Names { x: board.width - board.blockW; total: board.bug.strings.t("stat.sog") }
  }

  component Coat: Rectangle {
    id: coat
    required property color from
    required property color to
    height: parent.height
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: coat.from }
      GradientStop { position: 1; color: coat.to }
    }
  }
  // Like everything else on a broadcast.
  component Lean: Matrix4x4 {
    matrix: Qt.matrix4x4(1, -0.2, 0, board.lineH / 10, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
  }

  component Line: Item {
    id: line
    required property TeamSide team
    required property TeamSide other
    readonly property var numbers: board.table[team.side]
    readonly property bool ahead: team.score > other.score
    function said(count) { return count === null ? "" : Commons.I18n.formatNumber(count) }

    width: board.width; height: board.lineH
    clip: true

    // The numbers are on a dark part, whatever the color.
    Coat { width: parent.width; from: Qt.darker(line.team.primary, 2.6); to: Qt.darker(line.team.primary, 4) }
    Coat {
      x: -board.bug.px(10); width: board.nameW - x - board.bug.px(2)
      from: Qt.lighter(line.team.primary, 1.1); to: Qt.darker(line.team.primary, 1.2)
      transform: Lean {}
    }
    Logo {
      id: logo
      x: board.bug.px(4)
      anchors.verticalCenter: parent.verticalCenter
      height: parent.height * 1.18; width: height * 1.32
      source: line.team.kit.logo
    }
    BugText {
      bug: board.bug
      x: logo.x + logo.width + board.bug.px(8)
      width: board.nameW - x - board.bug.px(10)
      anchors.verticalCenter: parent.verticalCenter
      fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8
      text: Teams.nickname(line.team.abbrev)
      size: 24
      color: line.team.textColor
    }

    Row {
      x: board.width - 2 * board.blockW - board.gap
      height: parent.height
      Repeater {
        model: line.numbers.goals
        delegate: Cell { required property var modelData; text: line.said(modelData); size: 25; color: "#FFFFFF" }
      }
      Item {
        width: board.totalW; height: parent.height
        clip: true
        Rectangle {
          x: board.bug.px(6); width: parent.width - 2 * x; height: parent.height
          transform: Lean {}
          color: line.ahead ? board.bug.paper : Qt.rgba(0, 0, 0, 0.45)
        }
        Cell {
          width: parent.width
          text: line.said(line.team.score); size: 32
          color: line.ahead ? board.bug.ink : "#FFFFFF"
        }
      }
    }
    Row {
      x: board.width - board.blockW
      height: parent.height
      Repeater {
        model: line.numbers.shots
        delegate: Cell {
          required property var modelData
          text: line.said(modelData); size: 21; bold: false; color: "#C8C8C8"
        }
      }
      Cell { width: board.totalW; text: line.said(line.team.shots); size: 25; color: "#FFFFFF" }
    }
    Rectangle { anchors.fill: parent; color: "#FFFFFF"; opacity: mouse.containsMouse ? 0.08 : 0 }
    ClickArea { id: mouse; onClicked: board.bug.teamAsked(line.team.side) }
  }
  Line { team: board.bug.away; other: board.bug.home }
  Line { team: board.bug.home; other: board.bug.away }
}
