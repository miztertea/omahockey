import QtQuick

// A team's shots, or its shootout attempts, under a small label.
Column {
  id: shots

  required property var bug
  required property var team
  property bool labelled: true
  property color textColor: "#FFFFFF"
  property color dimColor: "#BDBDBD"
  property real size: 22
  property real dotSize: 11

  spacing: bug.px(-1)

  BugText {
    bug: shots.bug
    visible: shots.labelled && !shots.bug.shootout
    anchors.horizontalCenter: parent.horizontalCenter
    text: shots.bug.strings.t("shots")
    color: shots.dimColor
    size: 12
    bold: false
  }
  BugText {
    bug: shots.bug
    visible: !shots.bug.shootout
    anchors.horizontalCenter: parent.horizontalCenter
    text: String(shots.team.shots)
    color: shots.textColor
    size: shots.size
  }
  ShootoutDots {
    bug: shots.bug
    visible: shots.bug.shootout
    anchors.horizontalCenter: parent.horizontalCenter
    attempts: shots.team.attempts
    size: shots.dotSize
    takenColor: shots.dimColor
    emptyColor: Qt.alpha(shots.dimColor, 0.45)
  }
}
