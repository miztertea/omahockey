import QtQuick
import "../../data/Teams.js" as Teams
import "../../lib"

// What the panel is dressed in: a team's colors from the top of each side down
// into the dark, behind its logo, larger than life. One team can have both.
Item {
  id: backdrop

  required property var bug
  required property var away            // a kit, see Feed.kit
  required property var home

  clip: true

  // Out toward the middle, and all of it toward the bottom.
  component Half: Rectangle {
    id: half
    required property var kit
    property bool mirrored: false
    // The brighter, the darker: it would swallow the words.
    readonly property color paint: Qt.darker(kit.primary, 1 + 2.2 * Teams.luminance(kit.primary))
    x: mirrored ? parent.width - width : 0
    width: parent.width * 0.6; height: parent.height
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: half.mirrored ? 1 : 0; color: Qt.alpha(half.paint, 0.75) }
      GradientStop { position: half.mirrored ? 0 : 1; color: Qt.alpha(half.paint, 0) }
    }
  }
  Half { kit: backdrop.away }
  Half { kit: backdrop.home; mirrored: true }
  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0; color: Qt.alpha(backdrop.bug.dark, 0.1) }
      GradientStop {
        position: Math.min(1, backdrop.bug.px(420) / Math.max(1, backdrop.height))
        color: Qt.alpha(backdrop.bug.dark, 0.82)
      }
      GradientStop { position: 1; color: Qt.alpha(backdrop.bug.dark, 0.82) }
    }
  }
  component Crest: Logo {
    height: Math.min(parent.height * 0.9, backdrop.bug.px(420)); width: height * 1.5
    y: parent.height - height * 0.8
    opacity: 0.07
  }
  Crest { x: -width * 0.3; source: backdrop.away.logo; visible: backdrop.away.logo !== backdrop.home.logo }
  Crest { x: parent.width - width * 0.7; source: backdrop.home.logo }
}
