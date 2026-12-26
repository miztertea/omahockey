import QtQuick
import qs.Commons
import "../../data/Teams.js" as Teams
import "../../lib"

// A team's logo on its own color: they're drawn for dark backgrounds, and some
// would vanish into a light theme.
Rectangle {
  id: badge

  property string abbrev: ""
  required property var logoFor         // a team's logo, by its abbreviation

  radius: Math.min(Style.cornerRadius, Style.space(4))
  color: Qt.darker(Teams.colors(abbrev).primary, 1.45)

  Logo {
    anchors.fill: parent
    source: badge.abbrev ? badge.logoFor(badge.abbrev) : ""
  }
}
