import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../data/Teams.js" as Teams
import "../../data/Throwbacks.js" as Throwbacks
import "../../lib"
import "../../lib/Settings.js" as Settings
import "../controls"

// Who to follow. The list decides who gets the scorebug, and the bells who may
// come up by themselves and send notifications.
SettingsPage {
  id: root
  name: "teams"

  Section {
    visible: root.config.teams.length > 0
    title: root.strings.t("teams.mine")
    about: root.strings.t("teams.mineAbout")
    Column {
      width: parent.width
      spacing: Style.space(6)
      Repeater {
        model: root.config.teams
        delegate: TeamRow { width: parent.width }
      }
    }
  }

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

  Section {
    title: root.strings.t("teams.logos")
    about: root.strings.t("teams.logosAbout")
    Choice { page: root; key: "logos"; values: Throwbacks.ERAS }
  }

  // The team whose other logos are out.
  property string dressing: ""

  component TeamRow: Column {
    id: row
    required property string modelData
    required property int index
    TeamLine { width: parent.width; abbrev: row.modelData; index: row.index }
    Wardrobe { width: parent.width; abbrev: row.modelData }
  }

  // Every logo it has worn, to pick one for this team alone.
  component Wardrobe: Item {
    id: wardrobe
    required property string abbrev
    readonly property bool open: root.dressing === abbrev
    height: open ? logos.height + Style.space(14) : 0
    visible: height > 0
    clip: true
    Behavior on height { EaseOut { ms: 180 } }

    Row {
      id: logos
      y: Style.space(6)
      spacing: Style.space(6)
      Repeater {
        model: wardrobe.visible ? Throwbacks.choices(wardrobe.abbrev) : []
        delegate: Column {
          id: choice
          required property string modelData
          spacing: Style.space(2)
          TeamBadge {
            abbrev: wardrobe.abbrev
            kitFor: abbrev => root.feed.kit(abbrev, choice.modelData)
            width: Style.space(64); height: Style.space(46)
            readonly property bool on: root.feed.kit(abbrev).logo === kit.logo
              && root.feed.kit(abbrev).primary === kit.primary
            border.color: Commons.Color.accent
            border.width: on ? Math.max(2, Style.space(2)) : 0
            opacity: on || pick.containsMouse ? 1 : 0.6
            Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
            ClickArea {
              id: pick
              onClicked: root.changed(Settings.wear(root.config, wardrobe.abbrev, choice.modelData))
            }
          }
          Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.strings.t("logos." + choice.modelData)
            font.pixelSize: Style.font.caption
            muted: true
          }
        }
      }
    }
  }

  // A plate in the team's colors.
  component TeamLine: Rectangle {
    id: row
    required property string abbrev
    required property int index
    readonly property bool favorite: root.config.favorites.includes(abbrev)
    readonly property var kit: root.feed.kit(abbrev)
    readonly property color ink: Teams.textOn(kit.primary)
    height: Style.space(44)
    radius: Style.cornerRadius
    clip: true
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Qt.darker(row.kit.primary, 1.5) }
      GradientStop { position: 0.45; color: row.kit.primary }
      GradientStop { position: 1; color: Qt.darker(row.kit.primary, 1.25) }
    }

    Logo {
      anchors.verticalCenter: parent.verticalCenter
      x: parent.width * 0.5
      height: parent.height * 2.4; width: height * 1.5
      source: row.kit.logo
      opacity: 0.14
    }
    Rectangle { width: Style.space(4); height: parent.height; color: Teams.trim(row.kit) }
    Label {
      id: place
      x: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(18)
      text: Commons.I18n.formatNumber(row.index + 1)
      color: row.ink
      font { pixelSize: Style.font.heading; bold: true }
    }
    Rectangle {
      id: badge
      anchors.left: place.right
      width: Style.space(62); height: parent.height
      color: Qt.rgba(0, 0, 0, wardrobeButton.containsMouse ? 0.45 : 0.22)
      Logo { anchors { fill: parent; margins: Style.space(3) } source: row.kit.logo }
      ClickArea {
        id: wardrobeButton
        onClicked: root.dressing = root.dressing === row.abbrev ? "" : row.abbrev
      }
    }
    Label {
      anchors.left: badge.right; anchors.leftMargin: Style.space(12)
      anchors.right: buttons.left
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      text: Teams.find(row.abbrev).name
      color: row.ink
      font { pixelSize: Style.font.title; bold: true }
    }
    Row {
      id: buttons
      anchors { right: parent.right; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
      spacing: Style.space(2)
      RowButton {
        visible: row.index > 0
        foreground: row.ink
        iconText: "\u{F005D}"                               // arrow up
        tooltipText: root.strings.t("teams.up")
        onClicked: root.changed(Settings.moveUp(root.config, row.abbrev))
      }
      RowButton {
        foreground: row.ink
        iconText: row.favorite ? "\u{F009A}" : "\u{F0A91}"  // bell, and one crossed out
        tooltipText: root.strings.t(row.favorite ? "teams.bellOn" : "teams.bellOff")
        opacity: row.favorite ? 1 : 0.7
        onClicked: root.changed(Settings.toggleFavorite(root.config, row.abbrev))
      }
      RowButton {
        foreground: row.ink
        iconText: "\u{F0156}"                               // close
        tooltipText: root.strings.t("teams.drop")
        onClicked: root.changed(Settings.toggleTeam(root.config, row.abbrev))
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
      muted: true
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
          kitFor: root.feed.kit
          width: (division.width - 7 * badges.spacing) / 8; height: Math.round(width * 0.72)
          opacity: on || mouse.containsMouse ? 1 : 0.45
          border.color: Commons.Color.accent
          border.width: on ? Math.max(2, Style.space(2)) : 0
          Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
          ClickArea {
            id: mouse
            onClicked: root.changed(Settings.toggleTeam(root.config, badge.abbrev))
          }
        }
      }
    }
  }

  component RowButton: PanelActionButton {
    fontSize: Style.font.iconLarge
    size: Style.space(32)
  }
}
