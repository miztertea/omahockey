import QtQuick
import qs.Commons
import "../Model.js" as Model

// Stacked: one team on top of the other, the clock beside them.
Look {
  id: look
  readonly property real rowH: Math.round(33 * look.u)
  readonly property real gap: Math.max(1, Math.round(2 * look.u))
  readonly property real r: Math.round(8 * look.u)
  width: row.width; height: 2 * rowH + gap
  awayX: teams.x; awayW: teams.width
  homeX: teams.x; homeW: teams.width
  middle: teams.x + teams.width / 2
  awayScore: awayRow.score; homeScore: homeRow.score

  Rectangle { anchors.fill: parent; radius: look.r; color: look.bug.dark }
  Row {
    id: row
    height: parent.height
    Item {
      width: Math.round(100 * look.u); height: parent.height
      Column {
        anchors.centerIn: parent
        spacing: Math.round(7 * look.u)
        BugText {
          bug: look.bug
          visible: text !== ""
          anchors.horizontalCenter: parent.horizontalCenter
          text: look.bug.shortPeriod; color: look.bug.clockLabel ? "#C8C8C8" : "#FFFFFF"
          size: look.bug.clockLabel ? 22 : 32; most: Math.round(88 * look.u)
        }
        ClockText { bug: look.bug; anchors.horizontalCenter: parent.horizontalCenter; ink: "#FFFFFF"; size: 32; most: Math.round(88 * look.u) }
      }
    }
    Column {
      id: teams
      spacing: look.gap
      TeamRow { id: awayRow; side: "away"; abbrev: look.bug.awayAbbrev; record: look.bug.awayRecord; fill: look.bug.awayColors.p }
      TeamRow { id: homeRow; side: "home"; abbrev: look.bug.homeAbbrev; record: look.bug.homeRecord; fill: look.bug.homeColors.p }
    }
    Item {
      visible: !look.bug.nextMode
      width: Math.round((look.bug.shootout ? 88 : 54) * look.u); height: parent.height
      Shots { bug: look.bug; side: "away"; labelled: false; anchors.horizontalCenter: parent.horizontalCenter; y: (look.rowH - height) / 2 - (look.bug.shootout ? 0 : Math.round(3 * look.u)) }
      BugText { bug: look.bug; visible: !look.bug.shootout; anchors.centerIn: parent; text: look.bug.t("shots"); color: "#9A9A9A"; size: 12; bold: false }
      Shots { bug: look.bug; side: "home"; labelled: false; anchors.horizontalCenter: parent.horizontalCenter; y: look.rowH + look.gap + (look.rowH - height) / 2 + (look.bug.shootout ? 0 : Math.round(3 * look.u)) }
    }
    ListButton { bug: look.bug; height: parent.height }
  }

  component TeamRow: Item {
    id: line
    property string side: "away"
    property string abbrev: ""
    property string record: ""
    property color fill: "#333333"
    readonly property alias score: box
    width: name.width + (look.bug.nextMode ? past.width : box.width); height: look.rowH
    Rectangle {
      id: name
      width: Math.round(124 * look.u); height: parent.height
      color: line.fill
      Rectangle {
        width: Math.round(52 * look.u); height: parent.height
        clip: true
        color: Qt.darker(line.fill, 1.45)
        TeamLogo { bug: look.bug; tall: look.rowH; anchors.centerIn: parent; abbrev: line.abbrev }
      }
      BugText {
        bug: look.bug
        x: Math.round(52 * look.u) + (parent.width - Math.round(52 * look.u) - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        text: line.abbrev; size: 32; color: Model.textOn(String(line.fill))
      }
      Cover { bug: look.bug; side: line.side; anchors.fill: parent }
    }
    Score {
      id: box
      bug: look.bug; side: line.side
      x: name.width; width: Math.round(48 * look.u); height: parent.height
      size: 37
    }
    Rectangle {
      id: past
      visible: look.bug.nextMode
      x: name.width; width: Math.round(74 * look.u); height: parent.height
      color: line.fill
      BugText { bug: look.bug; anchors.centerIn: parent; text: line.record; size: 19; bold: false; opacity: 0.85; color: Model.textOn(String(line.fill)) }
    }
  }
}
