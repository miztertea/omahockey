import QtQuick
import qs.Commons
import "../../data/Teams.js" as Teams
import "../controls"

// All 32 logos in a row, a division at a time, to pick a team by.
Row {
  id: strip

  required property var kitFor
  required property var isOn            // whether a team is among those shown
  required property color accent
  property string hovered: ""
  signal picked(string abbrev)

  readonly property real gap: Style.space(3)
  readonly property real cell: (width - 3 * spacing - 28 * gap) / 32

  spacing: Style.space(12)
  Repeater {
    model: Teams.DIVISIONS
    delegate: Row {
      id: division
      required property string modelData
      spacing: strip.gap
      Repeater {
        model: Teams.TEAMS.filter(team => team.division === division.modelData)
        delegate: TeamButton {
          required property var modelData
          abbrev: modelData.abbrev
          kitFor: strip.kitFor
          on: strip.isOn(abbrev)
          accent: strip.accent
          width: strip.cell; height: Style.space(24)
          onClicked: strip.picked(abbrev)
          onHoveredChanged: if (hovered) strip.hovered = abbrev; else if (strip.hovered === abbrev) strip.hovered = ""
        }
      }
    }
  }
}
