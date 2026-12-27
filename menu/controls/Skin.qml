import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/Skins.js" as Skins

// A card in a team's colors: they run down from the top into the theme, behind
// the team's logo, larger than life.
Item {
  id: skin

  property var kit                      // see Feed.kit, or null for none

  readonly property color primary: kit?.primary ?? "transparent"
  readonly property real strength: kit ? Skins.strength(kit, Commons.Color) : 0
  visible: kit !== null
  z: -1
  clip: true
  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0; color: Util.alpha(skin.primary, skin.strength) }
      GradientStop { position: 0.35; color: Util.alpha(skin.primary, skin.strength * 0.4) }
      GradientStop { position: 1; color: Util.alpha(skin.primary, skin.strength * 0.1) }
    }
  }
  Logo {
    x: parent.width - width * 0.72; y: parent.height - height * 0.8
    height: parent.height * 0.9; width: height * 1.5
    source: skin.kit?.logo ?? ""
    opacity: 0.1
  }
}
