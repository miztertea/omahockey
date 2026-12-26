import QtQuick
import "../parts"

// Logos and scores on top, the clock on a bar down below.
Design {
  id: design

  readonly property real topH: px(46)
  readonly property real barH: px(25)
  readonly property real corner: px(8)

  width: teams.width + listButtonW; height: topH + barH
  awayX: 0; awayW: away.width
  homeX: home.x; homeW: home.width
  middle: teams.width / 2
  awayScore: away.score; homeScore: home.score

  Rectangle {
    y: design.topH; width: teams.width; height: design.barH
    color: design.bug.paper
    bottomLeftRadius: design.corner
    bottomRightRadius: design.bug.hasList ? 0 : design.corner
    Row {
      anchors.centerIn: parent
      spacing: design.px(12)
      BugText {
        bug: design.bug
        visible: text !== ""
        anchors.verticalCenter: parent.verticalCenter
        // The bar has room to say SHOOTOUT in full.
        text: design.bug.shootout ? design.bug.periodLabel : design.bug.shortPeriod
        color: "#4A4A4A"
        size: 24
      }
      ClockText { bug: design.bug; anchors.verticalCenter: parent.verticalCenter; size: 28 }
    }
  }

  Row {
    id: teams
    height: design.topH
    Half { id: away; team: design.bug.away; topLeftRadius: design.corner }
    Rectangle { width: Math.max(1, design.px(2)); height: parent.height; color: design.bug.paper }
    Half { id: home; team: design.bug.home; topRightRadius: design.bug.hasList ? 0 : design.corner }
  }
  ListButton { bug: design.bug; x: teams.width; height: parent.height }

  component Half: Rectangle {
    id: half
    required property var team
    readonly property alias score: scoreBox

    width: logo.width + design.px(116); height: design.topH
    color: team.primary

    Rectangle {
      id: logo
      width: design.px(70); height: parent.height
      clip: true
      color: half.team.shade
      topLeftRadius: half.topLeftRadius
      TeamLogo { bug: design.bug; team: half.team; boxHeight: design.topH; anchors.centerIn: parent }
    }
    Score {
      id: scoreBox
      bug: design.bug; team: half.team
      x: logo.width + design.px(5); y: design.px(5)
      width: design.px(50); height: parent.height - 2 * y
      radius: design.px(3)
      size: 44
    }
    Shots {
      bug: design.bug; team: half.team
      visible: !design.bug.nextMode
      x: logo.width + design.px(85) - width / 2
      anchors.verticalCenter: parent.verticalCenter
      textColor: half.team.textColor; dimColor: textColor
      size: 27; dotSize: 8
    }
    TeamName {
      bug: design.bug; team: half.team
      visible: design.bug.nextMode
      x: logo.width + (parent.width - logo.width - width) / 2
      anchors.verticalCenter: parent.verticalCenter
      size: team.record ? 34 : 40
    }
    Banner { bug: design.bug; team: half.team; anchors.fill: parent }
  }
}
