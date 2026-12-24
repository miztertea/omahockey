import QtQuick
import qs.Commons
import "../Model.js" as Model

// A side's shots, or its shootout attempts, under or beside a small label.
Column {
  id: shots
  required property var bug
  property string side: "away"
  property bool labelled: true
  property color ink: "#FFFFFF"
  property color dim: "#BDBDBD"
  property real size: 22
  property real dot: 11
  spacing: Math.round(-1 * bug.u)
  BugText {
    bug: shots.bug
    visible: shots.labelled && !shots.bug.shootout
    anchors.horizontalCenter: parent.horizontalCenter
    text: shots.bug.t("shots"); color: shots.dim; size: 12; bold: false
  }
  BugText {
    bug: shots.bug
    visible: !shots.bug.shootout
    anchors.horizontalCenter: parent.horizontalCenter
    text: shots.bug.game ? String(shots.bug.game[shots.side].sog) : ""; color: shots.ink; size: shots.size
  }
  SoDots {
    bug: shots.bug
    visible: shots.bug.shootout
    anchors.horizontalCenter: parent.horizontalCenter
    dot: shots.dot; taken: shots.dim; empty: Qt.alpha(shots.dim, 0.45)
    attempts: shots.side === "home" ? shots.bug.soHome : shots.bug.soAway
  }
}
