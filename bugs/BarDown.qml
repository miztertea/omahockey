import QtQuick
import qs.Commons
import "../Model.js" as Model

// Logos and scores on top, the clock on a bar down below.
Look {
  id: look
  readonly property real topH: Math.round(46 * look.u)
  readonly property real barH: Math.round(25 * look.u)
  readonly property real r: Math.round(8 * look.u)
  width: row.width + (bug.hasList ? list.width : 0); height: topH + barH
  awayX: 0; awayW: away.width
  homeX: home.x; homeW: home.width
  middle: row.width / 2
  awayScore: away.score; homeScore: home.score

  Rectangle {
    y: look.topH; width: row.width; height: look.barH
    color: look.bug.paper
    bottomLeftRadius: look.r; bottomRightRadius: look.bug.hasList ? 0 : look.r
    Row {
      anchors.centerIn: parent
      spacing: Math.round(12 * look.u)
      BugText { bug: look.bug; visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: look.bug.shootout ? look.bug.periodLabel : look.bug.shortPeriod; color: "#4A4A4A"; size: 24 }
      ClockText { bug: look.bug; anchors.verticalCenter: parent.verticalCenter; size: 28 }
    }
  }
  Row {
    id: row
    height: look.topH
    Team { id: away; side: "away"; abbrev: look.bug.awayAbbrev; record: look.bug.awayRecord; fill: look.bug.awayColors.p }
    Rectangle { width: Math.max(1, Math.round(2 * look.u)); height: parent.height; color: look.bug.paper }
    Team { id: home; side: "home"; abbrev: look.bug.homeAbbrev; record: look.bug.homeRecord; fill: look.bug.homeColors.p }
  }
  ListButton { id: list; bug: look.bug; x: row.width; height: parent.height }

  component Team: Rectangle {
    id: team
    property string side: "away"
    property string abbrev: ""
    property string record: ""
    property color fill: "#333333"
    readonly property alias score: box
    width: mark.width + Math.round(116 * look.u); height: look.topH
    color: fill
    topLeftRadius: side === "away" ? look.r : 0
    topRightRadius: side === "home" && !look.bug.hasList ? look.r : 0
    Rectangle {
      id: mark
      width: Math.round(70 * look.u); height: parent.height
      clip: true
      color: Qt.darker(team.fill, 1.45)
      topLeftRadius: team.topLeftRadius
      TeamLogo { bug: look.bug; tall: look.topH; anchors.centerIn: parent; abbrev: team.abbrev }
    }
    Score {
      id: box
      bug: look.bug; side: team.side
      x: mark.width + Math.round(5 * look.u); y: Math.round(5 * look.u)
      width: Math.round(50 * look.u); height: parent.height - 2 * y
      radius: Math.round(3 * look.u); size: 44
    }
    Shots {
      bug: look.bug; side: team.side
      visible: !look.bug.nextMode
      ink: Model.textOn(String(team.fill)); dim: ink; size: 27; dot: 8
      x: mark.width + Math.round(85 * look.u) - width / 2
      anchors.verticalCenter: parent.verticalCenter
    }
    TeamName {
      bug: look.bug
      visible: look.bug.nextMode
      abbrev: team.abbrev; record: team.record; fill: team.fill
      size: record ? 34 : 40
      x: mark.width + (parent.width - mark.width - width) / 2
      anchors.verticalCenter: parent.verticalCenter
    }
    Cover { bug: look.bug; side: team.side; anchors.fill: parent; leftRadius: 0 }
  }
}
