import QtQuick
import "../parts"

// The clock in a face-off circle, a team on either side of it.
Design {
  id: design

  readonly property real circleW: px(94)
  readonly property real wingW: px(176)
  readonly property real corner: px(16)
  // How far the wings reach in under the circle, and how far short of it the
  // tab stops, as the circle would cover its text.
  readonly property real tuck: px(14)
  readonly property real clear: px(10)

  width: 2 * (wingW - tuck) + circleW + listButtonW; height: circleW
  bodyY: px(14); bodyH: height - 2 * bodyY
  awayX: px(12); awayW: wingW - tuck + clear - awayX
  homeX: home.x + tuck - clear; homeW: wingW - tuck + clear - (bug.hasList ? 0 : awayX)
  middle: circle.x + circle.width / 2
  tabGrows: false
  awayScore: away.score; homeScore: home.score

  Wing { id: away; team: design.bug.away; topLeftRadius: design.corner; bottomLeftRadius: design.corner }
  Wing {
    id: home
    readonly property real endCorner: design.bug.hasList ? 0 : design.corner
    team: design.bug.home
    x: design.wingW - 2 * design.tuck + design.circleW
    topRightRadius: endCorner; bottomRightRadius: endCorner
  }
  ListButton {
    bug: design.bug
    x: home.x + home.width; y: design.bodyY; height: design.bodyH
    corner: design.corner
  }

  Rectangle {
    id: circle
    x: design.wingW - design.tuck
    width: design.circleW; height: width; radius: width / 2
    color: design.bug.dark
    border.color: design.bug.paper
    border.width: Math.max(2, design.px(3))

    Rectangle {
      anchors.fill: parent
      anchors.margins: design.px(5)
      radius: width / 2
      color: "transparent"
      border.color: "#C8102E"
      border.width: Math.max(1, design.px(2))
    }
    Column {
      anchors.centerIn: parent
      spacing: design.px(5)
      BugText {
        readonly property bool alone: design.bug.clockLabel === ""
        bug: design.bug
        visible: text !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        text: design.bug.shortPeriod
        color: alone ? "#FFFFFF" : "#C8C8C8"
        size: alone ? 38 : 21
        maxWidth: design.px(alone ? 68 : 56)
      }
      ClockText {
        bug: design.bug
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#FFFFFF"
        size: 30
        maxWidth: design.px(70)
      }
      BugText {
        bug: design.bug
        visible: !design.bug.nextMode && !design.bug.shootout
        anchors.horizontalCenter: parent.horizontalCenter
        text: design.bug.strings.t("shots")
        color: "#9A9A9A"
        size: 15
        bold: false
      }
    }
  }

  // The logo at the outside, the score over the shots by the circle.
  component Wing: Rectangle {
    id: wing
    required property var team
    readonly property alias score: scoreBox

    y: design.bodyY; width: design.wingW; height: design.bodyH
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: wing.team.isHome ? 1 : 0; color: Qt.darker(wing.team.primary, 1.7) }
      GradientStop { position: wing.team.isHome ? 0.4 : 0.6; color: wing.team.primary }
    }

    TeamLogo {
      bug: design.bug; team: wing.team; boxHeight: design.bodyH
      x: (wing.team.isHome ? wing.width - design.px(47) : design.px(47)) - width / 2
      anchors.verticalCenter: parent.verticalCenter
    }
    Score {
      id: scoreBox
      bug: design.bug; team: wing.team
      x: wing.team.isHome ? design.tuck : wing.width - design.tuck - width; y: design.px(4)
      width: design.px(54); height: design.px(42)
      radius: design.px(6)
      fill: wing.team.primary; textColor: wing.team.textColor
      size: 52
    }
    Shots {
      bug: design.bug; team: wing.team
      visible: !design.bug.nextMode
      labelled: false
      x: scoreBox.x + (scoreBox.width - width) / 2; y: design.px(54) - height / 2
      textColor: wing.team.textColor; dimColor: textColor
      size: 21; dotSize: 9
    }
    TeamName {
      bug: design.bug; team: wing.team
      visible: design.bug.nextMode
      x: scoreBox.x + (scoreBox.width - width) / 2 + design.px(wing.team.isHome ? 6 : -6)
      anchors.verticalCenter: parent.verticalCenter
      size: 32
    }
    Banner {
      bug: design.bug; team: wing.team
      x: wing.team.isHome ? design.tuck : 0; width: parent.width - design.tuck; height: parent.height
      leftRadius: wing.topLeftRadius; rightRadius: wing.topRightRadius
    }
  }
}
