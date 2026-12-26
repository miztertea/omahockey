import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../data/Teams.js" as Teams
import "../../lib/Settings.js" as Settings
import "../controls"

// Who to follow. The list decides who gets the scorebug, and the bells who may
// come up by themselves and send notifications.
SettingsPage {
  id: root

  Section {
    visible: root.config.teams.length > 0
    title: root.strings.t("teams.mine")
    about: root.strings.t("teams.mineAbout")
    Column {
      width: parent.width
      spacing: Style.space(2)
      Repeater {
        model: root.config.teams
        delegate: TeamRow { width: parent.width }
      }
    }
  }

  Divider { visible: root.config.teams.length > 0 }

  Section {
    title: root.strings.t("teams.all")
    about: root.strings.t("teams.allAbout")
    Column {
      width: parent.width
      spacing: Style.space(8)
      Repeater {
        model: Teams.DIVISIONS
        delegate: Division { width: parent.width }
      }
    }
  }

  component TeamRow: Item {
    id: row
    required property string modelData
    required property int index
    readonly property bool favorite: root.config.favorites.includes(modelData)
    height: Style.space(32)

    Label {
      id: place
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(20)
      text: Commons.I18n.formatNumber(row.index + 1)
      opacity: 0.6
    }
    TeamBadge {
      id: badge
      anchors.left: place.right
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(32); height: Style.space(23)
      abbrev: row.modelData
      logoFor: root.feed.logo
    }
    Label {
      anchors.left: badge.right; anchors.leftMargin: Style.space(10)
      anchors.right: buttons.left
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      text: Teams.find(row.modelData).name
    }
    Row {
      id: buttons
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      RowButton {
        iconText: "\u{F005D}"                               // arrow up
        enabled: row.index > 0
        onClicked: root.changed(Settings.moveUp(root.config, row.modelData))
      }
      RowButton {
        iconText: row.favorite ? "\u{F009A}" : "\u{F0A91}"  // bell, and one crossed out
        foreground: row.favorite ? Commons.Color.accent : Commons.Color.popups.text
        onClicked: root.changed(Settings.toggleFavorite(root.config, row.modelData))
      }
      RowButton {
        iconText: "\u{F0156}"                               // close
        onClicked: root.changed(Settings.toggleTeam(root.config, row.modelData))
      }
    }
  }

  component Division: Column {
    id: division
    required property string modelData
    spacing: Style.space(4)

    Label {
      text: root.strings.t("division." + division.modelData)
      font.pixelSize: Style.font.caption
      opacity: 0.7
    }
    Row {
      id: badges
      spacing: Style.space(4)
      Repeater {
        model: Teams.TEAMS.filter(team => team.division === division.modelData)
        delegate: TeamBadge {
          id: badge
          required property var modelData
          readonly property bool on: root.config.teams.includes(abbrev)
          abbrev: modelData.abbrev
          logoFor: root.feed.logo
          width: (division.width - 7 * badges.spacing) / 8; height: Math.round(width * 0.72)
          opacity: on || mouse.containsMouse ? 1 : 0.45
          border.color: Commons.Color.accent
          border.width: on ? Math.max(2, Style.space(2)) : 0
          Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
          MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.changed(Settings.toggleTeam(root.config, badge.abbrev))
          }
        }
      }
    }
  }

  component RowButton: PanelActionButton {
    foreground: Commons.Color.popups.text
    fontSize: Style.font.subtitle
    size: Style.space(28)
  }
}
