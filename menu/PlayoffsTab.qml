import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons
import "../data/Playoffs.js" as Playoffs
import "../data/Teams.js" as Teams
import "controls"

// The bracket: west on the left, east on the right, and the Cup in the middle.
// Laid out 1000 units wide, and drawn to fit whatever it's given.
Column {
  id: root

  required property var strings
  required property var feed
  required property var playoffs        // see Playoffs.js, or null

  readonly property var bracket: Playoffs.bracket(playoffs)
  // The matchups aren't final: a lock on the teams that are in for sure.
  readonly property bool guessing: bracket.state === "projected" || bracket.state === "filling"
  readonly property string lockGlyph: "\u{F033E}"
  readonly property string cupGlyph: "\u{F0538}"
  readonly property color ink: Commons.Color.popups.text

  readonly property real unit: width / 1000
  function px(n) { return Math.round(n * unit) }

  readonly property real boxW: 124
  readonly property real boxH: 84
  readonly property real columnW: 146
  // Where each series is: its column, and the middle of its box.
  readonly property var places: ({
    E: [0, 72], F: [0, 184], G: [0, 296], H: [0, 408], K: [1, 128], L: [1, 352], N: [2, 240],
    O: [3, 240],
    M: [4, 240], J: [5, 128], I: [5, 352], C: [6, 72], D: [6, 184], A: [6, 296], B: [6, 408]
  })

  spacing: Style.space(12)

  Item {
    width: root.width; height: root.px(452)

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: Util.alpha(root.ink, 0.35)
        strokeWidth: Math.max(1, 1.5 * root.unit)
        fillColor: "transparent"
        PathSvg { path: root.connectors() }
      }
    }

    // The rounds, over the top box in each column.
    Repeater {
      model: ["E", "K", "N", "O", "M", "J", "C"]
      delegate: Lettering {
        required property string modelData
        required property int index
        // Clear of the lines coming down into the later boxes.
        x: root.px(index * root.columnW + 17)
        y: root.px(root.places[modelData][1] - root.boxH / 2 - 8) - height
        width: root.px(root.boxW - 34)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: root.strings.t("round." + (4 - Math.abs(index - 3)))
        size: 11
        font.bold: true
        opacity: 0.75
      }
    }

    Repeater {
      model: Playoffs.LETTERS
      delegate: Series { required property string modelData; letter: modelData }
    }

    // The Cup, until somebody has won it.
    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: root.px(4)
      Lettering {
        visible: root.bracket.champion === ""
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.cupGlyph
        color: Commons.Color.accent
        size: 52
      }
      TeamBadge {
        visible: abbrev !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.px(96); height: root.px(64)
        abbrev: root.bracket.champion
        logoFor: root.feed.logo
      }
      Lettering {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.strings.t("playoffs.title").arg(root.bracket.year || "").trim()
        size: 17
        font.bold: true
      }
      Lettering {
        visible: text !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.bracket.champion ? root.strings.t("playoffs.champion").arg(Teams.nickname(root.bracket.champion))
          : root.guessing ? root.strings.t("playoffs.today") : ""
        color: Commons.Color.accent
        size: 14
        font.bold: root.bracket.champion !== ""
      }
    }
  }

  About {
    readonly property string about: root.bracket.state === "set" ? "" : root.strings.t("playoffs." + root.bracket.state)
    visible: about !== ""
    horizontalAlignment: Text.AlignHCenter
    text: root.bracket.state === "filling" ? about.arg(root.lockGlyph) : about
  }

  // The lines, as an SVG path: out of the side of each box, around a corner and
  // into the one its winner goes to.
  function connectors() {
    const corner = 8, u = n => n * unit
    const line = (from, to) => {
      const [fromColumn, fromY] = places[from], [toColumn, toY] = places[to]
      const across = toColumn > fromColumn ? 1 : -1, down = toY > fromY ? 1 : -1
      // The side of a box that faces across, or with -1 the other one.
      const side = (column, facing) => column * columnW + (across * facing > 0 ? boxW : 0)
      const start = `M${u(side(fromColumn, 1))} ${u(fromY)}`
      if (fromY === toY) return start + `H${u(side(toColumn, -1))}`
      const turn = side(toColumn, -1) + across * 14
      return start + `H${u(turn - across * corner)}`
        + `Q${u(turn)} ${u(fromY)} ${u(turn)} ${u(fromY + down * corner)}`
        + `V${u(toY - down * boxH / 2)}`
    }
    return Object.keys(Playoffs.FEEDERS)
      .map(to => Playoffs.FEEDERS[to].map(from => line(from, to)).join("")).join("")
  }

  component Lettering: Label {
    property real size: 12
    font.pixelSize: Math.max(8, root.px(size))
  }

  component Series: Rectangle {
    id: series
    property string letter: ""
    readonly property var sides: root.bracket.series[letter]
    readonly property bool ours: sides.some(side => root.feed.config.teams.includes(side.abbrev))

    x: root.px(root.places[letter][0] * root.columnW)
    y: root.px(root.places[letter][1] - root.boxH / 2)
    width: root.px(root.boxW); height: root.px(root.boxH)
    radius: Math.min(Style.cornerRadius, Style.space(8))
    color: Util.alpha(root.ink, 0.05)
    border.color: ours ? Commons.Color.accent : Util.alpha(root.ink, 0.2)
    border.width: Math.max(1, root.px(1))

    Repeater {
      model: series.sides
      delegate: Side { x: root.px(8); y: root.px(5 + index * 37); width: series.width - 2 * x }
    }
  }

  component Side: Item {
    id: side
    required property var modelData
    required property int index
    readonly property var team: modelData
    readonly property bool unsure: team.abbrev !== "" && !team.locked

    height: root.px(37)
    opacity: team.lost ? 0.55 : unsure ? 0.7 : 1

    TeamBadge {
      id: badge
      anchors.verticalCenter: parent.verticalCenter
      width: root.px(36); height: root.px(25)
      abbrev: side.team.abbrev
      logoFor: root.feed.logo
      // Nobody yet.
      Binding on color { when: badge.abbrev === ""; value: Util.alpha(root.ink, 0.08) }
    }
    Column {
      anchors.left: badge.right; anchors.leftMargin: root.px(7)
      anchors.verticalCenter: parent.verticalCenter
      Lettering {
        visible: text !== ""
        text: side.team.abbrev
        size: 14
        font.bold: !side.team.lost && !side.unsure
      }
      Lettering {
        visible: text !== ""
        text: side.team.seed
        size: 10
        opacity: 0.7
      }
    }
    Lettering {
      visible: root.guessing && side.team.locked
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: root.lockGlyph
      color: Commons.Color.accent
      size: 13
    }
    Lettering {
      visible: side.team.playing
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: Commons.I18n.formatNumber(side.team.wins)
      color: side.team.won ? Commons.Color.accent : root.ink
      size: 17
      font.bold: !side.team.lost
    }
  }
}
