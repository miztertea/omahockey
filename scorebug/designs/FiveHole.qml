import QtQuick
import "../parts"

// As little as will do: logos, score, clock.
Design {
  id: design

  readonly property real corner: px(7)

  width: strip.width; height: px(32)
  awayX: 0; awayW: away.width
  homeX: home.x; homeW: home.width
  middle: center.x + center.width / 2
  awayScore: away.score; homeScore: home.score

  Row {
    id: strip
    height: design.height

    Half { id: away; team: design.bug.away; leftRadius: design.corner }
    Rectangle {
      id: center
      width: Math.max(design.px(104), line.width + design.px(20)); height: parent.height
      color: design.bug.dark
      Row {
        id: line
        anchors.centerIn: parent
        spacing: design.px(8)
        Attempts { team: design.bug.away }
        BugText {
          bug: design.bug
          visible: text !== ""
          anchors.verticalCenter: parent.verticalCenter
          text: design.bug.shortPeriod
          color: design.bug.clockLabel ? "#BDBDBD" : "#FFFFFF"
          size: 22
        }
        ClockText { bug: design.bug; anchors.verticalCenter: parent.verticalCenter; color: "#FFFFFF"; size: 26 }
        Attempts { team: design.bug.home }
      }
    }
    Half { id: home; team: design.bug.home; rightRadius: design.bug.hasList ? 0 : design.corner }
    ListButton { bug: design.bug; height: parent.height; flat: true; size: 21; corner: design.corner }
  }

  component Attempts: ShootoutDots {
    required property var team
    bug: design.bug
    visible: design.bug.shootout
    anchors.verticalCenter: parent.verticalCenter
    attempts: team.attempts
    size: 9
  }

  component Half: Item {
    id: half
    required property var team
    property real leftRadius: 0
    property real rightRadius: 0
    readonly property alias score: scoreBox
    readonly property real scoreW: design.bug.nextMode ? 0 : scoreBox.width

    width: logo.width + scoreW; height: design.height

    Rectangle {
      id: logo
      x: half.team.isHome ? half.scoreW : 0
      width: design.px(52); height: parent.height
      clip: true
      color: Qt.darker(half.team.primary, 1.25)
      topLeftRadius: half.leftRadius; bottomLeftRadius: half.leftRadius
      topRightRadius: half.rightRadius; bottomRightRadius: half.rightRadius
      TeamLogo { bug: design.bug; team: half.team; boxHeight: design.height; anchors.centerIn: parent }
    }
    Score {
      id: scoreBox
      bug: design.bug; team: half.team
      x: half.team.isHome ? 0 : logo.width
      width: design.px(38); height: parent.height
      size: 34
    }
    Banner {
      bug: design.bug; team: half.team
      anchors.fill: parent
      brief: true
      leftRadius: half.leftRadius; rightRadius: half.rightRadius
    }
  }
}
