import QtQuick
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// The matchup, the way it opens a broadcast: both teams in their colors, and
// when it starts, or the score, between them.
Item {
  id: board

  required property var bug
  readonly property real slant: bug.px(26)
  readonly property real middle: bug.px(172)      // the plate, along its center line
  readonly property bool upcoming: bug.nextMode || bug.pregame
  readonly property real start: (bug.nextMode ? bug.nextGame : bug.game)?.start ?? 0
  // On the plate: when it starts, or the score.
  readonly property var words: upcoming ? [
    Format.date(start, bug.locale).toUpperCase(),
    Format.timeOfDay(start, bug.locale),
    start > bug.now ? Format.countdown(start - bug.now, bug.strings).toUpperCase() : ""
  ] : [bug.shortPeriod, bug.away.score + "–" + bug.home.score, bug.clockLabel]

  width: parent.width; height: bug.px(124)

  Canvas {
    id: paint
    readonly property color awayColor: board.bug.away.primary
    readonly property color homeColor: board.bug.home.primary
    readonly property color awayEdge: board.bug.away.accent
    readonly property color homeEdge: board.bug.home.accent
    anchors.fill: parent
    onAwayColorChanged: requestPaint()
    onHomeColorChanged: requestPaint()

    onPaint: {
      const c = getContext("2d"), w = width, h = height, lean = board.slant / 2, edge = board.bug.px(5)
      const from = (w - board.middle) / 2, to = (w + board.middle) / 2
      const shape = (x1, x2, straight1, straight2, fill) => {
        c.beginPath()
        c.moveTo(x1 + (straight1 ? 0 : lean), 0); c.lineTo(x2 + (straight2 ? 0 : lean), 0)
        c.lineTo(x2 - (straight2 ? 0 : lean), h); c.lineTo(x1 - (straight1 ? 0 : lean), h)
        c.closePath(); c.fillStyle = fill; c.fill()
      }
      const shaded = (x1, x2, color) => {
        const sheen = c.createLinearGradient(x1, 0, x2, h)
        sheen.addColorStop(0, Qt.darker(color, 1.7)); sheen.addColorStop(1, Qt.lighter(color, 1.12))
        return sheen
      }
      c.reset()
      c.beginPath(); c.roundedRect(0, 0, w, h, board.bug.px(6), board.bug.px(6)); c.clip()
      shape(0, from, true, false, shaded(0, from, awayColor))
      shape(to, w, false, true, shaded(w, to, homeColor))
      // Light through the rafters.
      for (let i = 0; i < 3; i++) {
        const x = from * (0.35 + i * 0.22), wide = board.bug.px(14 + 8 * i)
        shape(x, x + wide, false, false, "rgba(255, 255, 255, 0.045)")
        shape(w - x - wide, w - x, false, false, "rgba(255, 255, 255, 0.045)")
      }
      shape(from - edge, from, false, false, awayEdge)
      shape(to, to + edge, false, false, homeEdge)
      const plate = c.createLinearGradient(0, 0, 0, h)
      plate.addColorStop(0, "#2A2A2A"); plate.addColorStop(1, "#0C0C0C")
      shape(from, to, false, false, plate)
    }
  }

  component Team: Item {
    id: half
    required property TeamSide team
    x: team.isHome ? parent.width - width : 0
    width: (board.width - board.middle) / 2 - board.slant / 2; height: parent.height
    clip: true
    Logo {
      anchors.verticalCenter: parent.verticalCenter
      x: half.team.isHome ? half.width - width * 0.62 : -width * 0.38
      height: board.height * 1.9; width: height * 1.5
      source: half.team.kit.logo
      opacity: 0.13
    }
    Logo {
      id: crest
      anchors.verticalCenter: parent.verticalCenter
      x: half.team.isHome ? half.width - width - board.bug.px(8) : board.bug.px(8)
      height: board.bug.px(88); width: board.bug.px(124)
      source: half.team.kit.logo
    }
    Column {
      x: half.team.isHome ? board.bug.px(2) : crest.x + crest.width
      width: half.width - crest.width - board.bug.px(10)
      anchors.verticalCenter: parent.verticalCenter
      BugText {
        bug: board.bug
        anchors.horizontalCenter: parent.horizontalCenter
        text: half.team.abbrev
        size: 46
        color: half.team.textColor
      }
      BugText {
        bug: board.bug
        anchors.horizontalCenter: parent.horizontalCenter
        text: half.team.record
        size: 21
        color: half.team.textColor
        opacity: 0.85
      }
    }
  }
  Team { team: board.bug.away }
  Team { team: board.bug.home }

  Column {
    anchors.centerIn: parent
    component Line: BugText {
      bug: board.bug
      anchors.horizontalCenter: parent.horizontalCenter
      maxWidth: board.middle - board.slant
    }
    Line { visible: text !== ""; text: board.words[0]; size: 20; color: "#BDBDBD" }
    Line { text: board.words[1]; size: board.upcoming ? 34 : 50; color: "#FFFFFF" }
    Line { visible: text !== ""; text: board.words[2]; size: 19; color: board.bug.gold }
  }
}
