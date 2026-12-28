import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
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
  spacing: Style.space(whole ? 12 : 8)
  Repeater {
    model: Teams.DIVISIONS
    delegate: Card {
      id: division
      required property string modelData
      readonly property var teams: Teams.TEAMS.filter(team => team.division === modelData)
      readonly property real inset: Style.space(grid.whole ? 8 : 0)
      width: grid.width; height: badges.y + badges.height + inset
      color: grid.whole ? Util.alpha(Commons.Color.popups.text, 0.03) : "transparent"
      border.width: grid.whole ? 1 : 0

      AllBar {
        id: bar
        visible: grid.whole
        strings: grid.page.strings
        title: name.text
        on: division.teams.every(({ abbrev }) => grid.picked.includes(abbrev))
        width: parent.width
        onClicked: grid.wholeClicked(division.teams.map(team => team.abbrev))
      }
      Label {
        id: name
        visible: !grid.whole
        text: grid.page.strings.t("division." + division.modelData)
        font.pixelSize: Style.font.caption
        muted: true
      }
      Row {
        id: badges
        x: division.inset
        y: grid.whole ? bar.height + division.inset : name.height + Style.space(4)
        spacing: Style.space(grid.whole ? 8 : 4)
        Repeater {
          model: division.teams
          delegate: TeamButton {
            id: badge
            required property var modelData
            abbrev: modelData.abbrev
            kitFor: grid.page.feed.kit
            on: grid.picked.includes(abbrev)
            width: (division.width - 2 * division.inset - 7 * badges.spacing) / 8; height: Math.round(width * 0.68)
            onClicked: grid.clicked(abbrev)
            PanelToolTip { visible: badge.hovered; text: Teams.nickname(badge.abbrev) }
          }
        }
      }
    }
  }
}
