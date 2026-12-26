import QtQuick
import "../parts"

// Light as new ice, with a red line between the teams and a blue line before
// the clock.
Design {
  id: design

  readonly property real corner: px(8)
  readonly property color ice: "#F6F9FC"
  readonly property color slate: "#5B6673"

  width: strip.width; height: px(46)
  awayX: 0; awayW: away.width
  homeX: home.x; homeW: home.width
  middle: center.x + center.width / 2
  awayScore: away.score; homeScore: home.score

  Rectangle { anchors.fill: parent; radius: design.corner; color: design.ice }

  Row {
    id: strip
    height: design.height

    Half { id: away; team: design.bug.away; corner: design.corner }
    PaintedLine { paint: "#C8102E" }
    Half { id: home; team: design.bug.home }
    PaintedLine { paint: "#0B5CAB" }
    Item {
      id: center
      width: Math.max(design.px(140), line.width + design.px(28)); height: parent.height
      Row {
        id: line
        anchors.centerIn: parent
        spacing: design.px(10)
        BugText {
          bug: design.bug
          visible: text !== ""
          anchors.verticalCenter: parent.verticalCenter
          text: design.bug.shortPeriod
          color: design.slate
          size: design.bug.clockLabel ? 27 : 32
        }
        ClockText { bug: design.bug; anchors.verticalCenter: parent.verticalCenter; size: 34 }
      }
    }
    ListButton {
      bug: design.bug
      height: parent.height
      fill: "#E3EAF1"; hoverFill: "#CFD9E3"
      textColor: design.bug.ink; dimColor: design.slate; alertColor: "#C8102E"
    }
  }

  component PaintedLine: Item {
    property color paint
    width: design.px(10); height: design.height
    Rectangle {
      anchors.centerIn: parent
      width: Math.max(2, design.px(4)); height: parent.height
      color: parent.paint
    }
  }

  component Half: Item {
    id: half
    required property var team
    property real corner: 0
    readonly property alias score: scoreBox

    width: name.width + (design.bug.nextMode ? record.width : scoreBox.width + shots.width)
    height: design.height

    Rectangle {
      id: name
      width: design.px(78); height: parent.height
      color: half.team.primary
      topLeftRadius: half.corner; bottomLeftRadius: half.corner
      BugText {
        bug: design.bug
        anchors.centerIn: parent
        text: half.team.abbrev
        color: half.team.textColor
      }
    }
    Score {
      id: scoreBox
      bug: design.bug; team: half.team
      x: name.width; width: design.px(56); height: parent.height
      fill: design.ice
      size: 48
    }
    Item {
      id: shots
      visible: !design.bug.nextMode
      x: name.width + scoreBox.width
      width: design.px(design.bug.shootout ? 84 : 54); height: parent.height
      Shots {
        bug: design.bug; team: half.team
        anchors.centerIn: parent
        textColor: design.bug.ink; dimColor: design.slate
        size: 27
      }
    }
    Item {
      id: record
      visible: design.bug.nextMode
      x: name.width; width: design.px(84); height: parent.height
      BugText {
        bug: design.bug
        anchors.centerIn: parent
        text: half.team.record
        color: design.slate
        size: 21
        bold: false
      }
    }
    Banner {
      bug: design.bug; team: half.team
      width: name.width + (design.bug.nextMode ? 0 : scoreBox.width); height: parent.height
      leftRadius: half.corner
    }
  }
}
