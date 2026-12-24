import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "card"
import "Model.js" as Model
import "League.js" as League
import "Playoffs.js" as Playoffs

// The card's playoffs tab: the bracket, west on the left, east on the right,
// and the Cup in the middle. Drawn 1000 units wide, to fit whatever it's given.
Column {
  id: root

  property var strings: null
  property var feed: null
  // What there is to draw, as Playoffs.js keeps it.
  property var source: null

  readonly property var teams: feed ? feed.config.teams : []
  readonly property var tree: Playoffs.bracket(source)
  // The matchups aren't final: a lock on the teams that are in for sure.
  readonly property bool guessing: tree.state === "projected" || tree.state === "filling"
  readonly property string lock: "\u{F033E}"
  readonly property real u: width / 1000
  readonly property color ink: Commons.Color.popups.text
  readonly property color line: Util.alpha(ink, 0.35)

  readonly property real boxW: 124
  readonly property real boxH: 84
  readonly property real step: 146         // from one column to the next
  // Middles of the boxes: x by column, y within the bracket.
  readonly property var places: ({
    E: [0, 72], F: [0, 184], G: [0, 296], H: [0, 408], K: [1, 128], L: [1, 352], N: [2, 240],
    O: [3, 240],
    M: [4, 240], J: [5, 128], I: [5, 352], C: [6, 72], D: [6, 184], A: [6, 296], B: [6, 408]
  })

  spacing: Style.space(12)

  Item {
    width: root.width
    height: Math.round(452 * root.u)

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: root.line
        strokeWidth: Math.max(1, 1.5 * root.u)
        fillColor: "transparent"
        PathSvg { path: root.connectors() }
      }
    }

    Repeater {
      model: ["E", "K", "N", "O", "M", "J", "C"]
      delegate: PlayoffText {
        required property string modelData
        required property int index
        readonly property int round: 3 - Math.abs(index - 3)
        // Clear of the lines coming down into the later boxes.
        x: Math.round((index * root.step + 17) * root.u)
        width: Math.round((root.boxW - 34) * root.u)
        y: Math.round((root.places[modelData][1] - root.boxH / 2 - 8) * root.u) - height
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        size: 11
        font.bold: true
        opacity: 0.75
        text: root.strings.t("round." + (round + 1))
      }
    }

    Repeater {
      model: Playoffs.LETTERS
      delegate: Series { required property string modelData; letter: modelData }
    }

    // The Cup, until somebody has won it.
    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      y: 0
      spacing: Math.round(4 * root.u)
      PlayoffText {
        visible: !root.tree.champion
        anchors.horizontalCenter: parent.horizontalCenter
        size: 52
        color: Commons.Color.accent
        text: "\u{F0538}"
      }
      Chip {
        visible: root.tree.champion !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        abbrev: root.tree.champion
        width: Math.round(96 * root.u); height: Math.round(64 * root.u)
      }
      PlayoffText {
        anchors.horizontalCenter: parent.horizontalCenter
        size: 17
        font.bold: true
        text: root.strings.t("playoffs.title").arg(root.tree.year || "").trim()
      }
      PlayoffText {
        visible: text !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        size: 14
        font.bold: root.tree.champion !== ""
        color: Commons.Color.accent
        text: root.tree.champion ? root.strings.t("playoffs.champion").arg(League.nickname(root.tree.champion))
          : root.guessing ? root.strings.t("playoffs.today") : ""
      }
    }
  }

  About {
    visible: root.tree.state !== "set"
    horizontalAlignment: Text.AlignHCenter
    text: root.tree.state === "filling" ? root.strings.t("playoffs.filling").arg(root.lock) : root.strings.t("playoffs." + root.tree.state)
  }

  // Out of a box's side, around the corner and into the next one.
  function connectors() {
    var d = "", r = 8
    for (var l in Playoffs.FEEDS) {
      var to = places[l]
      Playoffs.FEEDS[l].forEach(function(from) {
        var at = places[from], right = to[0] > at[0]
        var x0 = at[0] * step + (right ? boxW : 0)
        if (l === "O") {
          d += "M" + x0 * u + " " + at[1] * u + "H" + (to[0] * step + (right ? 0 : boxW)) * u
          return
        }
        var x1 = to[0] * step + (right ? 14 : boxW - 14)
        var down = to[1] > at[1] ? 1 : -1
        d += "M" + x0 * u + " " + at[1] * u + "H" + (x1 + (right ? -r : r)) * u
          + "Q" + x1 * u + " " + at[1] * u + " " + x1 * u + " " + (at[1] + down * r) * u
          + "V" + (to[1] - down * boxH / 2) * u
      })
    }
    return d
  }

  component PlayoffText: Text {
    property real size: 12
    textFormat: Text.PlainText
    color: root.ink
    font.family: Style.font.family
    font.pixelSize: Math.max(8, Math.round(size * root.u))
  }

  // On the team's own color, as in the schedule.
  component Chip: Rectangle {
    id: chip
    property string abbrev: ""
    radius: Math.min(Style.cornerRadius, Style.space(4))
    color: abbrev ? Qt.darker(Model.colorsFor(abbrev).p, 1.45) : Util.alpha(root.ink, 0.08)
    Image {
      anchors.fill: parent
      sourceSize.width: width * 2; sourceSize.height: height * 2
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      source: root.feed && chip.abbrev ? root.feed.logo(chip.abbrev) : ""
    }
  }

  component Series: Rectangle {
    id: box
    property string letter: ""
    readonly property var sides: root.tree.series[letter]
    readonly property bool ours: sides.some(function(t) { return root.teams.indexOf(t.abbrev) >= 0 })
    x: Math.round(root.places[letter][0] * root.step * root.u)
    y: Math.round((root.places[letter][1] - root.boxH / 2) * root.u)
    width: Math.round(root.boxW * root.u)
    height: Math.round(root.boxH * root.u)
    radius: Math.min(Style.cornerRadius, Style.space(8))
    color: Util.alpha(root.ink, 0.05)
    border.width: Math.max(1, Math.round(root.u))
    border.color: ours ? Commons.Color.accent : Util.alpha(root.ink, 0.2)

    Repeater {
      model: box.sides
      delegate: Item {
        id: side
        required property var modelData
        required property int index
        x: Math.round(8 * root.u)
        y: Math.round((5 + index * 37) * root.u)
        width: box.width - 2 * x
        height: Math.round(37 * root.u)
        readonly property bool faint: modelData.lost || (modelData.abbrev !== "" && !modelData.locked)
        opacity: modelData.lost ? 0.55 : faint ? 0.7 : 1

        Chip {
          id: mark
          anchors.verticalCenter: parent.verticalCenter
          width: Math.round(36 * root.u); height: Math.round(25 * root.u)
          abbrev: side.modelData.abbrev
        }
        Column {
          anchors.left: mark.right
          anchors.leftMargin: Math.round(7 * root.u)
          anchors.verticalCenter: parent.verticalCenter
          PlayoffText {
            visible: side.modelData.abbrev !== ""
            size: 14
            font.bold: !side.faint
            text: side.modelData.abbrev
          }
          PlayoffText {
            visible: text !== ""
            size: 10
            opacity: 0.7
            text: side.modelData.seed
          }
        }
        PlayoffText {
          visible: root.guessing && side.modelData.locked
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          size: 13
          color: Commons.Color.accent
          text: root.lock
        }
        PlayoffText {
          visible: side.modelData.on
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          size: 17
          font.bold: !side.modelData.lost
          color: side.modelData.won ? Commons.Color.accent : root.ink
          text: Commons.I18n.formatNumber(side.modelData.wins)
        }
      }
    }
  }
}
