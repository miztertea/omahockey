import QtQuick
import qs.Commons
import "../../data/Teams.js" as Teams

// A team's logo on its own color: they're drawn for dark backgrounds, and some
// would vanish into a light theme.
Rectangle {
  id: badge

  property string abbrev: ""
  required property var logoFor         // a team's logo, by its abbreviation

  radius: Math.min(Style.cornerRadius, Style.space(4))
  color: Qt.darker(Teams.colors(abbrev).primary, 1.45)

  Image {
    anchors.fill: parent
    sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
    fillMode: Image.PreserveAspectFit
    mipmap: true
    asynchronous: true
    source: badge.abbrev ? badge.logoFor(badge.abbrev) : ""
  }
}
