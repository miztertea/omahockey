import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../data/Teams.js" as Teams
import "../lib/Settings.js" as Settings
import "controls"

// The teams, notifications and the rest. It changes nothing itself: every edit
// goes out as changed(values), to be saved.
Column {
  id: root

  required property var strings
  required property var feed
  readonly property var config: feed.config
  signal changed(var values)

  spacing: Style.space(22)

  Section {
    title: root.strings.t("settings.teams")
    about: root.strings.t(root.config.teams.length ? "settings.teamsAbout" : "settings.pick")

    // The followed ones, in order.
    Column {
      width: parent.width
      visible: root.config.teams.length > 0
      spacing: Style.space(2)
      Repeater {
        model: root.config.teams
        delegate: TeamRow { width: parent.width }
      }
    }

    // Everyone, by division.
    Column {
      width: parent.width
      spacing: Style.space(8)
      Repeater {
        model: Teams.DIVISIONS
        delegate: Division { width: parent.width }
      }
    }
  }

  Divider {}

  Section {
    title: root.strings.t("settings.notifications")
    about: root.strings.t("settings.notificationsAbout")

    Option { key: "notifications"; label: root.strings.t("settings.notify") }
    Column {
      visible: root.config.notifications
      x: Style.space(16)
      width: parent.width - x
      spacing: parent.spacing
      Repeater {
        model: ["notifySoon", "notifyStart", "notifyGoals", "notifyAgainst", "notifyFinal"]
        delegate: Option {
          required property string modelData
          key: modelData
          label: root.strings.t("settings." + modelData)
        }
      }
    }
  }

  Divider {}

  Section {
    title: root.strings.t("settings.general")

    Choice {
      label: root.strings.t("settings.barText")
      options: ["always", "live", "never"].map(value => ({ value, label: root.strings.t("barText." + value) }))
      value: root.config.barText
      onPicked: barText => root.changed({ barText })
    }
    Option { key: "autoRefresh"; label: root.strings.t("settings.background") }
  }

  component Option: Switch {
    required property string key
    checked: root.config[key]
    onToggled: on => root.changed({ [key]: on })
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
        iconText: row.favorite ? "\u{F04CE}" : "\u{F04D2}"  // star, and its outline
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
