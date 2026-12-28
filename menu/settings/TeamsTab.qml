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
  // The teams themselves stay.
  fresh: Object.assign(standard(["logos", "ownLogos"]), { favorites: config.teams.slice(0, 1) })
  // For someone with half the league, two abreast.
  readonly property bool many: config.teams.length > 6

  Section {
    visible: root.config.teams.length > 0
    title: root.strings.t("teams.mine")
    corner: Bell {
      visible: root.config.teams.length > 1
      on: root.config.favorites.length === root.config.teams.length
      tooltipText: root.strings.t("teams.bells")
      onClicked: root.changed(Settings.toggleBells(root.config))
    }
    Grid {
      id: list
      width: parent.width
      columns: root.many ? 2 : 1
      spacing: Style.space(6)
      Repeater {
        model: root.config.teams
        delegate: TeamRow { width: (list.width - (list.columns - 1) * list.spacing) / list.columns }
      }
    }
  }

  Section {
    title: root.strings.t("teams.select")
    AllBar {
      width: parent.width
      strings: root.strings
      title: root.strings.t("teams.league")
      on: root.config.teams.length === Teams.TEAMS.length
      onClicked: root.changed(Settings.toggleTeams(root.config, Teams.TEAMS.map(team => team.abbrev)))
    }
    TeamGrid {
      page: root
      picked: root.config.teams
      onClicked: abbrev => root.changed(Settings.toggleTeam(root.config, abbrev))
      whole: true
      onWholeClicked: abbrevs => root.changed(Settings.toggleTeams(root.config, abbrevs))
    }
  }

  Section {
    title: root.strings.t("teams.logos")
    Segments {
      width: parent.width; height: Style.space(40)
      stretch: true
      options: Throwbacks.ERAS.map(value => ({ value, label: root.strings.t("logos." + value) }))
      value: root.config.logos
      onPicked: logos => root.changed({ logos })
    }
  }

  // The team whose other logos are out.
  property string dressing: ""
  function dress(abbrev) { dressing = dressing === abbrev ? "" : abbrev }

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

    Flow {
      id: logos
      y: Style.space(6)
      width: parent.width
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
            width: Style.space(96); height: Style.space(65)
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
    height: Style.space(root.many ? 44 : 56)
    radius: Style.cornerRadius
    clip: true
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Qt.darker(row.kit.primary, 1.5) }
      GradientStop { position: 0.45; color: row.kit.primary }
      GradientStop { position: 1; color: Qt.darker(row.kit.primary, 1.25) }
    }

    Logo {
      visible: !root.many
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
      font { pixelSize: Style.font.display * 0.8; bold: true }
    }
    Rectangle {
      id: badge
      anchors.left: place.right
      width: Style.space(root.many ? 60 : 82); height: parent.height
      color: Qt.rgba(0, 0, 0, wardrobeButton.containsMouse ? 0.45 : 0.22)
      Logo { anchors { fill: parent; margins: Style.space(3) } source: row.kit.logo }
      ClickArea {
        id: wardrobeButton
        onClicked: root.dress(row.abbrev)
      }
      PanelToolTip { visible: wardrobeButton.containsMouse; text: root.strings.t("teams.dress") }
    }
    Label {
      anchors.left: badge.right; anchors.leftMargin: Style.space(12)
      anchors.right: buttons.left
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      text: root.many ? Teams.nickname(row.abbrev) : Teams.find(row.abbrev).name
      color: row.ink
      font { pixelSize: root.many ? Style.font.title : Style.font.heading; bold: true }
    }
    Row {
      id: buttons
      anchors { right: parent.right; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
      spacing: Style.space(2)
      RowButton {
        visible: row.index > 0
        foreground: row.ink
        iconText: root.many ? "\u{F013F}" : "\u{F005D}"     // one arrow up, or all the way
        tooltipText: root.strings.t(root.many ? "teams.top" : "teams.up")
        onClicked: root.changed((root.many ? Settings.moveToTop : Settings.moveUp)(root.config, row.abbrev))
      }
      RowButton {
        foreground: row.ink
        iconText: row.abbrev in root.config.ownLogos ? "\u{F0A7B}" : "\u{F053F}"   // a jersey, filled in for its own
        tooltipText: root.strings.t("teams.dress")
        onClicked: root.dress(row.abbrev)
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

  component RowButton: PanelActionButton {
    fontSize: Style.font.iconLarge
    size: Style.space(root.many ? 30 : 38)
  }
}
