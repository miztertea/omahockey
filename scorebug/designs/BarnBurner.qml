import QtQuick
import "../../data/Teams.js" as Teams
import "../../lib"
import "../parts"

// The full broadcast strip.
Design {
  id: design

  readonly property real barH: px(52)
  readonly property real corner: px(8)
  readonly property real endCorner: bug.hasList ? 0 : corner

  width: strip.width; height: barH
  awayX: 0; awayW: awayLogo.width + awayName.width
  homeX: homeName.x; homeW: homeName.width + homeLogo.width
  middle: center.x + center.width / 2
  tabGrows: false
  awayScore: awayScoreBox; homeScore: homeScoreBox

  Row {
    id: strip
    height: design.barH

    LogoBox { id: awayLogo; team: design.bug.away; leftRadius: design.corner }
    NameBox { id: awayName; team: design.bug.away }
    ScoreBox { id: awayScoreBox; team: design.bug.away }

    // The period and clock over the shots, or for the next game the day and
    // the time of puck drop.
    Rectangle {
      id: center
      width: Math.max(design.px(124), lines.width + design.px(20))
      height: design.barH
      color: design.bug.dark
      Behavior on width { EaseOut {} }

      Column {
        id: lines
        anchors.centerIn: parent
        spacing: design.px(3)

        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: design.px(6)
          BugText {
            bug: design.bug
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: design.bug.periodLabel
            color: "#FFFFFF"
            size: 27
          }
          Rectangle {
            visible: design.bug.clockLabel !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: clock.width + design.px(14); height: design.px(22)
            radius: design.px(3)
            color: design.bug.paper
            ClockText { id: clock; bug: design.bug; anchors.centerIn: parent }
          }
        }

        // One of these three, all as tall, so the top line doesn't move.
        Item {
          visible: design.bug.intermission
          anchors.horizontalCenter: parent.horizontalCenter
          width: intermission.width; height: design.px(19)
          BugText {
            id: intermission
            bug: design.bug
            anchors.centerIn: parent
            text: design.bug.strings.t("intermissionLong")
            color: "#E8E8E8"
            size: 17
            font.letterSpacing: design.px(1.5)
          }
        }
        Row {
          visible: design.bug.shootout
          anchors.horizontalCenter: parent.horizontalCenter
          height: design.px(19)
          spacing: design.px(10)
          Attempts { team: design.bug.away }
          Attempts { team: design.bug.home }
        }
        Row {
          visible: !design.bug.nextMode && !design.bug.intermission && !design.bug.shootout
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: design.px(5)
          ShotsBox { team: design.bug.away }
          BugText {
            bug: design.bug
            anchors.verticalCenter: parent.verticalCenter
            text: design.bug.strings.t("shots")
            color: "#BDBDBD"
            size: 13
            bold: false
          }
          ShotsBox { team: design.bug.home }
        }
      }
    }

    ScoreBox { id: homeScoreBox; team: design.bug.home }
    NameBox { id: homeName; team: design.bug.home }
    LogoBox { id: homeLogo; team: design.bug.home; rightRadius: design.endCorner }
    ListButton { bug: design.bug; height: design.barH }
  }

  Banner {
    bug: design.bug; team: design.bug.away
    x: design.awayX; width: design.awayW; height: design.barH
    leftRadius: design.corner
  }
  Banner {
    bug: design.bug; team: design.bug.home
    x: design.homeX; width: design.homeW; height: design.barH
    rightRadius: design.endCorner
  }

  component LogoBox: Rectangle {
    required property var team
    property real leftRadius: 0
    property real rightRadius: 0
    topLeftRadius: leftRadius; bottomLeftRadius: leftRadius
    topRightRadius: rightRadius; bottomRightRadius: rightRadius
    width: Math.round(design.barH * 1.3); height: design.barH
    clip: true
    color: team.shade
    TeamLogo { bug: design.bug; team: parent.team; boxHeight: design.barH; anchors.centerIn: parent }
  }

  component NameBox: Rectangle {
    required property var team
    width: design.px(118); height: design.barH
    color: team.primary
    TeamName { bug: design.bug; team: parent.team; anchors.centerIn: parent }
  }

  component Attempts: ShootoutDots {
    required property var team
    bug: design.bug
    anchors.verticalCenter: parent.verticalCenter
    attempts: team.attempts
  }

  component ScoreBox: Score {
    bug: design.bug
    width: design.px(62); height: design.barH
  }

  component ShotsBox: Rectangle {
    required property var team
    width: Math.max(design.px(28), count.width + design.px(8)); height: design.px(19)
    radius: design.px(3)
    color: team.accent
    border.color: Qt.lighter(color, 1.6)
    border.width: Teams.isDark(color) ? 1 : 0
    BugText {
      id: count
      bug: design.bug
      anchors.centerIn: parent
      text: String(parent.team.shots)
      color: Teams.textOn(parent.color)
      size: 21
    }
  }
}
