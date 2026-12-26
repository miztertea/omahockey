import QtQuick

// A team's abbreviation, with its record tucked underneath.
Column {
  id: name

  required property var bug
  required property var team
  property real size: team.record ? 38 : 44

  spacing: bug.px(-3)

  BugText {
    bug: name.bug
    anchors.horizontalCenter: parent.horizontalCenter
    text: name.team.abbrev
    color: name.team.textColor
    size: name.size
  }
  BugText {
    bug: name.bug
    visible: text !== ""
    anchors.horizontalCenter: parent.horizontalCenter
    text: name.team.record
    color: name.team.textColor
    size: 17
    bold: false
    opacity: 0.85
  }
}
