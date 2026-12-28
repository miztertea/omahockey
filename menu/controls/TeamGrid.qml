import QtQuick
import qs.Commons
import "../../data/Teams.js" as Teams

// All 32 teams, by division, to click.
Column {
  id: grid

  required property SettingsPage page
  property var picked: []               // the ones that are on
  signal clicked(string abbrev)
  property bool whole: false            // a division can be picked too
  signal wholeClicked(var abbrevs)

  width: parent.width
  spacing: Style.space(8)
  Repeater {
    model: Teams.DIVISIONS
    delegate: Column {
      id: division
      required property string modelData
      readonly property var teams: Teams.TEAMS.filter(team => team.division === modelData)
      width: grid.width
      spacing: Style.space(4)

      Item {
        width: parent.width; height: grid.whole ? all.height : title.height
        Label {
          id: title
          anchors.verticalCenter: parent.verticalCenter
          text: grid.page.strings.t("division." + division.modelData)
          font.pixelSize: Style.font.caption
          muted: true
        }
        AllButton {
          id: all
          visible: grid.whole
          anchors.right: parent.right
          strings: grid.page.strings
          on: division.teams.every(({ abbrev }) => grid.picked.includes(abbrev))
          onClicked: grid.wholeClicked(division.teams.map(team => team.abbrev))
        }
      }
      Row {
        id: badges
        spacing: Style.space(4)
        Repeater {
          model: division.teams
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
