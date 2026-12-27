import QtQuick
import qs.Commons
import "../../lib"

// A card in a team's colors: they run down from the top into the theme, behind
// the team's logo, larger than life.
Item {
  id: skin

  property var kit                      // see Feed.kit

  z: -1
  clip: true
  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0; color: Util.alpha(skin.kit.primary, 0.55) }
      GradientStop { position: 0.35; color: Util.alpha(skin.kit.primary, 0.22) }
      GradientStop { position: 1; color: Util.alpha(skin.kit.primary, 0.06) }
    }
  }
  Logo {
    x: parent.width - width * 0.72; y: parent.height - height * 0.8
    height: parent.height * 0.9; width: height * 1.5
    source: skin.kit.logo
    opacity: 0.1
  }
}
