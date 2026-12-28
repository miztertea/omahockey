import QtQuick
import qs.Commons
import "../../data/Teams.js" as Teams
import "../../lib"

// A team's logo on its own color: they're drawn for dark backgrounds, and some
// would vanish into a light theme.
Rectangle {
  id: badge

  property string abbrev: ""
  required property var kitFor          // a team's logo and colors, see Feed.kit
  property color beside: "black"        // the text around it: next to light text it needs no plate
  readonly property var kit: kitFor(abbrev)

  radius: Math.min(Style.cornerRadius, Style.space(4))
  color: Teams.luminance(beside) > 0.4 ? "transparent" : Qt.darker(kit.primary, 1.45)

  Logo {
    anchors.fill: parent
    source: badge.kit.logo
  }
}
