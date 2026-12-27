import QtQuick
import qs.Commons
import "../../data/Teams.js" as Teams

// All 32 teams, by division, to click.
Column {
  id: grid

  required property SettingsPage page
  property var picked: []               // the ones that are on
  signal clicked(string abbrev)

  width: parent.width
  spacing: Style.space(8)
  Repeater {
    model: Teams.DIVISIONS
    delegate: Column {
      id: division
      required property string modelData
      width: grid.width
      spacing: Style.space(4)

      Label {
        text: grid.page.strings.t("division." + division.modelData)
        font.pixelSize: Style.font.caption
        muted: true
      }
      Row {
        id: badges
        spacing: Style.space(4)
        Repeater {
          model: Teams.TEAMS.filter(team => team.division === division.modelData)
          delegate: TeamButton {
            required property var modelData
            abbrev: modelData.abbrev
            kitFor: grid.page.feed.kit
            on: grid.picked.includes(abbrev)
            width: (division.width - 7 * badges.spacing) / 8; height: Math.round(width * 0.72)
            onClicked: grid.clicked(abbrev)
          }
        }
      }
    }
  }
}
