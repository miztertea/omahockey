import QtQuick
import qs.Commons
import "../Model.js" as Model

// The clock in a face-off circle, a team on either side of it.
Look {
  id: look
  readonly property real ring: Math.round(94 * look.u)
  readonly property real wing: Math.round(176 * look.u)
  readonly property real r: Math.round(16 * look.u)
  // How far the wings reach in under the circle.
  readonly property real tuck: Math.round(14 * look.u)
  width: 2 * (wing - tuck) + ring + (bug.hasList ? list.width : 0); height: ring
  bodyY: Math.round(14 * look.u); bodyH: height - 2 * bodyY
  // Short of the circle, which would cover the tab's text.
  readonly property real clear: Math.round(10 * look.u)
  tabGrows: false
  awayX: Math.round(12 * look.u); awayW: wing - tuck + clear - awayX
  homeX: homeWing.x + tuck - clear; homeW: wing - tuck + clear - (bug.hasList ? 0 : awayX)
  middle: circle.x + circle.width / 2
  awayScore: awayWing.score; homeScore: homeWing.score

  Wing { id: awayWing; x: 0; side: "away"; abbrev: look.bug.awayAbbrev; record: look.bug.awayRecord; fill: look.bug.awayColors.p }
  Wing {
    id: homeWing
    x: look.wing - 2 * look.tuck + look.ring
    side: "home"; abbrev: look.bug.homeAbbrev; record: look.bug.homeRecord; fill: look.bug.homeColors.p
  }
  ListButton { id: list; bug: look.bug; x: homeWing.x + homeWing.width; y: look.bodyY; height: look.bodyH; rounding: look.r }

  Rectangle {
    id: circle
    x: look.wing - look.tuck; width: look.ring; height: width; radius: width / 2
    color: look.bug.dark
    border.color: look.bug.paper; border.width: Math.max(2, Math.round(3 * look.u))
    Rectangle {
      anchors.fill: parent; anchors.margins: Math.round(5 * look.u)
      radius: width / 2; color: "transparent"
      border.color: "#C8102E"; border.width: Math.max(1, Math.round(2 * look.u))
    }
    Column {
      anchors.centerIn: parent
      spacing: Math.round(5 * look.u)
      BugText {
        bug: look.bug
        visible: text !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        text: look.bug.shortPeriod; color: look.bug.clockLabel ? "#C8C8C8" : "#FFFFFF"
        size: look.bug.clockLabel ? 21 : 38; most: Math.round(68 * look.u)
      }
      ClockText { bug: look.bug; anchors.horizontalCenter: parent.horizontalCenter; ink: "#FFFFFF"; size: 30; most: Math.round(70 * look.u) }
      BugText {
        bug: look.bug
        visible: !look.bug.nextMode && !look.bug.shootout
        anchors.horizontalCenter: parent.horizontalCenter
        text: look.bug.t("shots"); color: "#9A9A9A"; size: 13; bold: false
      }
    }
  }

  // Logo at the outside, the score and shots by the circle.
  component Wing: Rectangle {
    id: wingBox
    property string side: "away"
    property string abbrev: ""
    property string record: ""
    property color fill: "#333333"
    readonly property bool home: side === "home"
    readonly property alias score: box
    readonly property real scoreX: home ? look.tuck : width - look.tuck - box.width
    y: look.bodyY; width: look.wing; height: look.bodyH
    color: fill
    topLeftRadius: home ? 0 : look.r; bottomLeftRadius: topLeftRadius
    topRightRadius: home && !look.bug.hasList ? look.r : 0; bottomRightRadius: topRightRadius
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: wingBox.home ? 1 : 0; color: Qt.darker(wingBox.fill, 1.7) }
      GradientStop { position: wingBox.home ? 0.4 : 0.6; color: wingBox.fill }
    }
    TeamLogo {
      bug: look.bug; tall: look.bodyH; abbrev: wingBox.abbrev
      x: (wingBox.home ? wingBox.width - Math.round(47 * look.u) : Math.round(47 * look.u)) - width / 2
      anchors.verticalCenter: parent.verticalCenter
    }
    Score {
      id: box
      bug: look.bug; side: wingBox.side
      x: wingBox.scoreX; y: Math.round(4 * look.u)
      width: Math.round(54 * look.u); height: Math.round(42 * look.u)
      radius: Math.round(6 * look.u)
      fill: wingBox.fill; ink: Model.textOn(String(wingBox.fill))
      size: 52
    }
    Shots {
      bug: look.bug; side: wingBox.side; labelled: false
      visible: !look.bug.nextMode
      size: 21; dot: 9
      ink: Model.textOn(String(wingBox.fill)); dim: ink
      x: wingBox.scoreX + (box.width - width) / 2
      y: Math.round(54 * look.u) - height / 2
    }
    TeamName {
      bug: look.bug
      visible: look.bug.nextMode
      abbrev: wingBox.abbrev; record: wingBox.record; fill: wingBox.fill
      size: 32
      x: wingBox.scoreX + (box.width - width) / 2 + Math.round((wingBox.home ? 6 : -6) * look.u)
      anchors.verticalCenter: parent.verticalCenter
    }
    Cover {
      bug: look.bug; side: wingBox.side
      x: wingBox.home ? look.tuck : 0; width: parent.width - look.tuck; height: parent.height
      leftRadius: wingBox.topLeftRadius; rightRadius: wingBox.topRightRadius
    }
  }
}
