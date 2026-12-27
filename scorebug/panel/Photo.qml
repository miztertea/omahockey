import QtQuick
import "../../lib"

// The end of a card or a row: a player in the team's light, or its logo without a
// picture. It melts into the rest of the card.
Item {
  id: frame

  required property var bug
  required property string team
  required property string photo
  required property color ground        // the card's color
  property bool mirrored: false         // at the right end
  readonly property var kit: bug.kitFor(team)

  clip: true

  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0; color: Qt.lighter(frame.kit.primary, 1.15) }
      GradientStop { position: 1; color: Qt.darker(frame.kit.primary, 2) }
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
    x: frame.mirrored ? 0 : parent.width - width
    width: parent.width * 0.3; height: parent.height
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: frame.mirrored ? 1 : 0; color: Qt.alpha(frame.ground, 0) }
      GradientStop { position: frame.mirrored ? 0 : 1; color: frame.ground }
    }
  }
  Rectangle {
    x: frame.mirrored ? parent.width - width : 0
    width: frame.bug.px(3); height: parent.height
    color: frame.kit.accent
  }
}
