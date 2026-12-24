import QtQuick
import qs.Commons
import "../Model.js" as Model

// Light as new ice, with a red line between the teams and a blue line before
// the clock.
Look {
  id: look
  readonly property real h: Math.round(46 * look.u)
  readonly property real r: Math.round(8 * look.u)
  readonly property color ice: "#F6F9FC"
  readonly property color slate: "#5B6673"
  width: row.width; height: h
  awayX: 0; awayW: away.width
  homeX: home.x; homeW: home.width
  middle: when.x + when.width / 2
  awayScore: away.score; homeScore: home.score

  Rectangle { anchors.fill: parent; radius: look.r; color: look.ice }
  Row {
    id: row
    height: look.h
    Team { id: away; side: "away"; abbrev: look.bug.awayAbbrev; record: look.bug.awayRecord; fill: look.bug.awayColors.p }
    Line { paint: "#C8102E" }
    Team { id: home; side: "home"; abbrev: look.bug.homeAbbrev; record: look.bug.homeRecord; fill: look.bug.homeColors.p }
    Line { paint: "#0B5CAB" }
    Item {
      id: when
      width: Math.max(Math.round(140 * look.u), inner.width + Math.round(28 * look.u)); height: parent.height
      Row {
        id: inner
        anchors.centerIn: parent
        spacing: Math.round(10 * look.u)
        BugText { bug: look.bug; visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: look.bug.shortPeriod; color: look.slate; size: look.bug.clockLabel ? 27 : 32 }
        ClockText { bug: look.bug; anchors.verticalCenter: parent.verticalCenter; size: 34 }
      }
    }
    ListButton { bug: look.bug; height: look.h; fill: "#E3EAF1"; hover: "#CFD9E3"; ink: look.bug.ink; dim: look.slate; alert: "#C8102E" }
  }

  component Line: Item {
    property color paint
    width: Math.round(10 * look.u); height: look.h
    Rectangle { anchors.centerIn: parent; width: Math.max(2, Math.round(4 * look.u)); height: parent.height; color: parent.paint }
  }

  component Team: Item {
    id: team
    property string side: "away"
    property string abbrev: ""
    property string record: ""
    property color fill: "#333333"
    readonly property alias score: box
    readonly property real corner: side === "away" ? look.r : 0
    width: chip.width + (look.bug.nextMode ? past.width : box.width + sog.width); height: look.h
    Rectangle {
      id: chip
      width: Math.round(78 * look.u); height: parent.height
      color: team.fill
      topLeftRadius: team.corner; bottomLeftRadius: team.corner
      BugText { bug: look.bug; anchors.centerIn: parent; text: team.abbrev; size: 40; color: Model.textOn(String(team.fill)) }
    }
    Score { id: box; bug: look.bug; side: team.side; x: chip.width; width: Math.round(56 * look.u); height: parent.height; fill: look.ice; size: 48 }
    Item {
      id: sog
      visible: !look.bug.nextMode
      x: chip.width + box.width; width: Math.round((look.bug.shootout ? 84 : 54) * look.u); height: parent.height
      Shots { bug: look.bug; side: team.side; anchors.centerIn: parent; ink: look.bug.ink; dim: look.slate; size: 27 }
    }
    Item {
      id: past
      visible: look.bug.nextMode
      x: chip.width; width: Math.round(84 * look.u); height: parent.height
      BugText { bug: look.bug; anchors.centerIn: parent; text: team.record; size: 21; bold: false; color: look.slate }
    }
    Cover { bug: look.bug; side: team.side; width: chip.width + (look.bug.nextMode ? 0 : box.width); height: parent.height; leftRadius: team.corner }
  }
}
