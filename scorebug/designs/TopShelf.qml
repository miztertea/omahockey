import QtQuick
import "../parts"

// Stacked: one team on top of the other, the clock beside them.
Design {
  id: design

  readonly property real rowH: px(33)
  readonly property real gap: Math.max(1, px(2))

  width: strip.width; height: 2 * rowH + gap
  awayX: teams.x; awayW: teams.width
  homeX: teams.x; homeW: teams.width
  middle: teams.x + teams.width / 2
  awayScore: away.score; homeScore: home.score

  Rectangle { anchors.fill: parent; radius: design.px(8); color: design.bug.dark }

  Row {
    id: strip
    height: parent.height

    Item {
      width: design.px(100); height: parent.height
      Column {
        anchors.centerIn: parent
        spacing: design.px(7)
        BugText {
          readonly property bool alone: design.bug.clockLabel === ""
          bug: design.bug
          visible: text !== ""
          anchors.horizontalCenter: parent.horizontalCenter
          text: design.bug.shortPeriod
          color: alone ? "#FFFFFF" : "#C8C8C8"
          size: alone ? 32 : 22
          maxWidth: design.px(88)
        }
        ClockText {
          bug: design.bug
          anchors.horizontalCenter: parent.horizontalCenter
          color: "#FFFFFF"
          size: 32
          maxWidth: design.px(88)
        }
      }
    }

    Column {
      id: teams
      spacing: design.gap
      TeamRow { id: away; team: design.bug.away }
      TeamRow { id: home; team: design.bug.home }
    }

    // One label for both teams' shots, between them.
    Item {
      readonly property real spread: design.bug.shootout ? 0 : design.px(3)
      visible: !design.bug.nextMode
      width: design.px(design.bug.shootout ? 88 : 54); height: parent.height
      Shots {
        bug: design.bug; team: design.bug.away
        labelled: false
        anchors.horizontalCenter: parent.horizontalCenter
        y: (design.rowH - height) / 2 - parent.spread
      }
      BugText {
        bug: design.bug
        visible: !design.bug.shootout
        anchors.centerIn: parent
        text: design.bug.strings.t("shots")
        color: "#9A9A9A"
        size: 12
        bold: false
      }
      Shots {
        bug: design.bug; team: design.bug.home
        labelled: false
        anchors.horizontalCenter: parent.horizontalCenter
        y: design.rowH + design.gap + (design.rowH - height) / 2 + parent.spread
      }
    }
    ListButton { bug: design.bug; height: parent.height }
  }

  component TeamRow: Item {
    id: row
    required property var team
    readonly property alias score: scoreBox

    width: name.width + (design.bug.nextMode ? record.width : scoreBox.width); height: design.rowH

    Rectangle {
      id: name
      width: design.px(124); height: parent.height
      color: row.team.primary
      Rectangle {
        id: logo
        width: design.px(52); height: parent.height
        clip: true
        color: row.team.shade
        TeamLogo { bug: design.bug; team: row.team; boxHeight: design.rowH; anchors.centerIn: parent }
      }
      BugText {
        bug: design.bug
        x: logo.width + (parent.width - logo.width - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        text: row.team.abbrev
        color: row.team.textColor
        size: 32
      }
      Banner { bug: design.bug; team: row.team; anchors.fill: parent }
    }
    Score {
      id: scoreBox
      bug: design.bug; team: row.team
      x: name.width; width: design.px(48); height: parent.height
      size: 37
    }
    Rectangle {
      id: record
      visible: design.bug.nextMode
      x: name.width; width: design.px(74); height: parent.height
      color: row.team.primary
      BugText {
        bug: design.bug
        anchors.centerIn: parent
        text: row.team.record
        color: row.team.textColor
        size: 19
        bold: false
        opacity: 0.85
      }
    }
  }
}
