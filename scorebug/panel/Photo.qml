import QtQuick
import qs.Commons
import "../../data/Teams.js" as Teams
import "../../lib"

// The end of a card or a row: a player in the team's light, or its logo without a
// picture.
Item {
  id: frame

  required property var bug
  required property string team
  required property string photo
  property bool mirrored: false         // at the right end
  readonly property var kit: bug.kitFor(team)
  readonly property color primary: kit.primary

  clip: true

  Rectangle {
    anchors.fill: parent
    // Lit from above, and nearly out at the bottom.
    gradient: Gradient {
      GradientStop { position: 0; color: Util.mix(frame.primary, Qt.color("white"), 0.16) }
      GradientStop { position: 0.4; color: frame.primary }
      GradientStop { position: 1; color: Qt.darker(frame.primary, 3.2) }
    }
  }
  Logo {
    anchors.centerIn: parent
    visible: !face.ready
    width: parent.width * 0.7; height: width
    source: frame.kit.logo
  }
  Headshot { id: face; bug: frame.bug; anchors.fill: parent; photo: frame.photo }
  Rectangle {
    x: frame.mirrored ? parent.width - width : 0
    width: frame.bug.px(3); height: parent.height
    color: Teams.trim(frame.kit)
  }
}
