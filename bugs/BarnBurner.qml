import QtQuick
import qs.Commons
import "../Model.js" as Model

// The full broadcast strip.
Look {
  id: look
  readonly property real h: Math.round(52 * look.u)
  width: row.width; height: h
  awayX: 0; awayW: awayLogoBox.width + awayName.width
  homeX: homeName.x; homeW: homeName.width + homeLogoBox.width
  middle: centerSeg.x + centerSeg.width / 2
  tabGrows: false
  awayScore: awayBox; homeScore: homeBox

  Row {
    id: row
    height: look.h

    // Away logo
    Rectangle {
      id: awayLogoBox
      width: Math.round(look.h * 1.3); height: look.h
      clip: true
      topLeftRadius: Math.round(8 * look.u); bottomLeftRadius: Math.round(8 * look.u)
      color: Qt.darker(look.bug.awayColors.p, 1.45)
      TeamLogo { bug: look.bug; tall: look.h; anchors.centerIn: parent; abbrev: look.bug.awayAbbrev }
    }
    // Away name
    Rectangle {
      id: awayName
      width: Math.round(118 * look.u); height: look.h
      color: look.bug.awayColors.p
      TeamName { bug: look.bug; anchors.centerIn: parent; abbrev: look.bug.awayAbbrev; record: look.bug.awayRecord; fill: look.bug.awayColors.p }
    }
    // Away score
    Score { id: awayBox; bug: look.bug; side: "away"; width: Math.round(62 * look.u); height: look.h }
    // Center: period and clock on top, shots underneath. In "next" mode it
    // holds the date and the puck-drop time.
    Rectangle {
      id: centerSeg
      width: Math.max(Math.round(124 * look.u), centerCol.width + Math.round(20 * look.u))
      height: look.h
      color: look.bug.dark
      Behavior on width {
        NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
      Column {
        id: centerCol
        anchors.centerIn: parent
        spacing: Math.round(3 * look.u)
        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: Math.round(6 * look.u)
          BugText {
            bug: look.bug
            id: periodText
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: look.bug.periodLabel; color: "#FFFFFF"; size: 27
          }
          Rectangle {
            id: clockBox
            visible: look.bug.clockLabel !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: clockText.width + Math.round(14 * look.u)
            height: Math.round(22 * look.u)
            radius: Math.round(3 * look.u)
            color: look.bug.paper
            ClockText { id: clockText; bug: look.bug; anchors.centerIn: parent }
          }
        }
        // Same height as the shot tabs, so the top line doesn't move.
        Item {
          visible: look.bug.intermission
          anchors.horizontalCenter: parent.horizontalCenter
          width: intText.width; height: Math.round(19 * look.u)
          BugText {
            bug: look.bug
            id: intText
            anchors.centerIn: parent
            text: look.bug.t("intermissionLong"); color: "#E8E8E8"; size: 17
            font.letterSpacing: Math.round(1.5 * look.u)
          }
        }
        Row {
          visible: look.bug.shootout
          anchors.horizontalCenter: parent.horizontalCenter
          height: Math.round(19 * look.u)
          spacing: Math.round(10 * look.u)
          SoDots { bug: look.bug; anchors.verticalCenter: parent.verticalCenter; attempts: look.bug.soAway }
          SoDots { bug: look.bug; anchors.verticalCenter: parent.verticalCenter; attempts: look.bug.soHome }
        }
        Row {
          visible: !look.bug.nextMode && !look.bug.intermission && !look.bug.shootout
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: Math.round(5 * look.u)
          ShotTab { value: look.bug.game ? look.bug.game.away.sog : 0; fill: look.bug.awayColors.a }
          BugText {
            bug: look.bug
            anchors.verticalCenter: parent.verticalCenter
            text: look.bug.t("shots"); color: "#BDBDBD"; size: 13; bold: false
          }
          ShotTab { value: look.bug.game ? look.bug.game.home.sog : 0; fill: look.bug.homeColors.a }
        }
      }
    }
    Score { id: homeBox; bug: look.bug; side: "home"; width: Math.round(62 * look.u); height: look.h }
    Rectangle {
      id: homeName
      width: Math.round(118 * look.u); height: look.h
      color: look.bug.homeColors.p
      TeamName { bug: look.bug; anchors.centerIn: parent; abbrev: look.bug.homeAbbrev; record: look.bug.homeRecord; fill: look.bug.homeColors.p }
    }
    Rectangle {
      id: homeLogoBox
      width: Math.round(look.h * 1.3); height: look.h
      clip: true
      topRightRadius: look.bug.hasList ? 0 : Math.round(8 * look.u); bottomRightRadius: look.bug.hasList ? 0 : Math.round(8 * look.u)
      color: Qt.darker(look.bug.homeColors.p, 1.45)
      TeamLogo { bug: look.bug; tall: look.h; anchors.centerIn: parent; abbrev: look.bug.homeAbbrev }
    }
    ListButton { bug: look.bug; height: look.h }
  }

  Cover { bug: look.bug; side: "away"; x: look.awayX; width: look.awayW; height: look.h; leftRadius: Math.round(8 * look.u) }
  Cover { bug: look.bug; side: "home"; x: look.homeX; width: look.homeW; height: look.h; rightRadius: look.bug.hasList ? 0 : Math.round(8 * look.u) }

  component ShotTab: Rectangle {
    property int value: 0
    property color fill: "#CE1126"
    width: Math.max(Math.round(28 * look.u), shotText.width + Math.round(8 * look.u))
    height: Math.round(19 * look.u)
    radius: Math.round(3 * look.u)
    color: fill
    border.color: Qt.lighter(fill, 1.6)
    border.width: Model.luminance(String(fill)) < 0.03 ? 1 : 0
    BugText { bug: look.bug; id: shotText; anchors.centerIn: parent; text: String(parent.value); color: Model.textOn(String(parent.fill)); size: 21 }
  }
}
