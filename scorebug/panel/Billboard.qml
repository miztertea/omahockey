import QtQuick
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"
import "Paint.js" as Paint

// The matchup, the way it opens a broadcast: both teams in their colors, and
// when it starts, or the score, between them. A click on a team opens its page.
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
      const slab = shape => Paint.slab(c, h, lean, shape)
      c.reset()
      c.beginPath(); c.roundedRect(0, 0, w, h, board.bug.px(6), board.bug.px(6)); c.clip()
      slab({ from: 0, to: from, straightFrom: true, fill: Paint.shaded(c, h, 0, from, awayColor) })
      slab({ from: to, to: w, straightTo: true, fill: Paint.shaded(c, h, w, to, homeColor) })
      const beams = [0.35, 0.57, 0.79].map(share => from * share)
      Paint.beams(c, h, lean, beams.concat(beams.map((x, i) => w - x - board.bug.px(14 + 8 * i))), board.bug.unit)
      slab({ from: from - edge, to: from, fill: awayEdge })
      slab({ from: to, to: to + edge, fill: homeEdge })
      const plate = c.createLinearGradient(0, 0, 0, h)
      plate.addColorStop(0, "#2A2A2A"); plate.addColorStop(1, "#0C0C0C")
      slab({ from, to, fill: plate })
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
    Rectangle { anchors.fill: parent; color: "#FFFFFF"; opacity: mouse.containsMouse ? 0.08 : 0 }
    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: board.bug.teamAsked(half.team.side)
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
