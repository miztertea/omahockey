import QtQuick

// A team's logo on a darker shade of its color, cropped to the box.
Rectangle {
  id: box

  required property var bug
  required property var team
  property real leftRadius: 0
  property real rightRadius: 0

  topLeftRadius: leftRadius; bottomLeftRadius: leftRadius
  topRightRadius: rightRadius; bottomRightRadius: rightRadius
  clip: true
  color: team.shade
  TeamLogo { bug: box.bug; team: box.team; boxHeight: box.height; anchors.centerIn: parent }
}
