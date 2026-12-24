import QtQuick
import qs.Commons
import "../Model.js" as Model

// As little as will do: logos, score, clock.
Look {
  id: look
  readonly property real h: Math.round(32 * look.u)
  readonly property real r: Math.round(7 * look.u)
  width: row.width; height: h
  awayX: 0; awayW: away.width
  homeX: home.x; homeW: home.width
  middle: when.x + when.width / 2
  awayScore: away.score; homeScore: home.score

  Row {
    id: row
    height: look.h
    Team { id: away; side: "away"; abbrev: look.bug.awayAbbrev; fill: look.bug.awayColors.p }
    Rectangle {
      id: when
      width: Math.max(Math.round(104 * look.u), inner.width + Math.round(20 * look.u)); height: parent.height
      color: look.bug.dark
      Row {
        id: inner
        anchors.centerIn: parent
        spacing: Math.round(8 * look.u)
        SoDots { bug: look.bug; visible: look.bug.shootout; anchors.verticalCenter: parent.verticalCenter; attempts: look.bug.soAway; dot: 9 }
        BugText { bug: look.bug; visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: look.bug.shortPeriod; color: look.bug.clockLabel ? "#BDBDBD" : "#FFFFFF"; size: 22 }
        ClockText { bug: look.bug; anchors.verticalCenter: parent.verticalCenter; ink: "#FFFFFF"; size: 26 }
        SoDots { bug: look.bug; visible: look.bug.shootout; anchors.verticalCenter: parent.verticalCenter; attempts: look.bug.soHome; dot: 9 }
      }
    }
    Team { id: home; side: "home"; abbrev: look.bug.homeAbbrev; fill: look.bug.homeColors.p }
    ListButton { bug: look.bug; height: look.h; flat: true; size: 21; rounding: look.r }
  }

  component Team: Item {
    id: team
    property string side: "away"
    property string abbrev: ""
    property color fill: "#333333"
    readonly property bool home: side === "home"
    readonly property alias score: box
    width: mark.width + (look.bug.nextMode ? 0 : box.width); height: look.h
    Rectangle {
      id: mark
      x: team.home && !look.bug.nextMode ? box.width : 0
      width: Math.round(52 * look.u); height: parent.height
      clip: true
      color: Qt.darker(team.fill, 1.25)
      topLeftRadius: team.home ? 0 : look.r; bottomLeftRadius: topLeftRadius
      topRightRadius: team.home && !look.bug.hasList ? look.r : 0; bottomRightRadius: topRightRadius
      TeamLogo { bug: look.bug; tall: look.h; anchors.centerIn: parent; abbrev: team.abbrev }
    }
    Score { id: box; bug: look.bug; side: team.side; x: team.home ? 0 : mark.width; width: Math.round(38 * look.u); height: parent.height; size: 34 }
    Cover { bug: look.bug; side: team.side; anchors.fill: parent; brief: true; leftRadius: mark.topLeftRadius; rightRadius: mark.topRightRadius }
  }
}
