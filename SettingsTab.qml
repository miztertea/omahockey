import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "card"
import "Model.js" as Model
import "League.js" as League

// The card's last tab. It changes nothing itself: every edit goes out as
// changed(values), to be saved.
Column {
  id: root

  property var strings: null
  property var feed: null
  signal changed(var values)
  readonly property var config: feed ? feed.config : League.readSettings(null)

  spacing: Style.space(22)

  Section {
    title: root.strings.t("settings.teams")
    about: root.strings.t(root.config.teams.length ? "settings.teamsAbout" : "settings.pick")

    // Followed teams, in order
    Column {
      width: parent.width
      visible: root.config.teams.length > 0
      spacing: Style.space(2)
      Repeater {
        model: root.config.teams
        delegate: Item {
          id: row
          required property string modelData
          required property int index
          width: parent.width
          height: Style.space(32)
          Label { id: place; anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; width: Style.space(20); text: Commons.I18n.formatNumber(row.index + 1); opacity: 0.6 }
          TeamTile { id: face; anchors.verticalCenter: parent.verticalCenter; anchors.left: place.right; width: Style.space(32); abbrev: row.modelData }
          Label {
            anchors.left: face.right; anchors.leftMargin: Style.space(10); anchors.right: buttons.left
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: League.team(row.modelData).name
          }
          Row {
            id: buttons
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            Glyph {
              text: "\u{F005D}"
              dim: row.index === 0
              onClicked: root.changed(League.moveUp(root.config, row.modelData))
            }
            Glyph {
              readonly property bool on: root.config.favorites.indexOf(row.modelData) >= 0
              text: on ? "\u{F04CE}" : "\u{F04D2}"
              color: on ? Commons.Color.accent : Commons.Color.popups.text
              onClicked: root.changed(League.toggleFavorite(root.config, row.modelData))
            }
            Glyph {
              text: "\u{F0156}"
              onClicked: root.changed(League.toggleTeam(root.config, row.modelData))
            }
          }
        }
      }
    }

    // Everyone, by division
    Column {
      width: parent.width
      spacing: Style.space(8)
      Repeater {
        model: ["Atlantic", "Metropolitan", "Central", "Pacific"]
        delegate: Column {
          id: division
          required property string modelData
          width: root.width
          spacing: Style.space(4)
          Label { text: root.strings.t("division." + division.modelData); font.pixelSize: Style.font.caption; opacity: 0.7 }
          Row {
            id: tiles
            spacing: Style.space(4)
            readonly property real tile: (division.width - 7 * spacing) / 8
            Repeater {
              model: League.TEAMS.filter(function(t) { return t.division === division.modelData })
              delegate: TeamTile {
                id: tile
                required property var modelData
                readonly property bool on: root.config.teams.indexOf(modelData.abbrev) >= 0
                abbrev: modelData.abbrev
                width: tiles.tile
                opacity: on || tileMouse.containsMouse ? 1 : 0.45
                border.color: Commons.Color.accent
                border.width: on ? Math.max(2, Style.space(2)) : 0
                Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
                MouseArea {
                  id: tileMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.changed(League.toggleTeam(root.config, tile.modelData.abbrev))
                }
              }
            }
          }
        }
      }
    }
  }

  PanelSeparator { foreground: Commons.Color.popups.text }

  Section {
    title: root.strings.t("settings.notifications")
    about: root.strings.t("settings.notificationsAbout")

    Switch { page: root; label: root.strings.t("settings.notify"); key: "notifications" }
    Column {
      visible: root.config.notifications
      x: Style.space(16)
      width: parent.width - x
      spacing: parent.spacing
      Switch { page: root; label: root.strings.t("settings.notifySoon"); key: "notifySoon" }
      Switch { page: root; label: root.strings.t("settings.notifyStart"); key: "notifyStart" }
      Switch { page: root; label: root.strings.t("settings.notifyGoals"); key: "notifyGoals" }
      Switch { page: root; label: root.strings.t("settings.notifyAgainst"); key: "notifyAgainst" }
      Switch { page: root; label: root.strings.t("settings.notifyFinal"); key: "notifyFinal" }
    }
  }

  PanelSeparator { foreground: Commons.Color.popups.text }

  Section {
    title: root.strings.t("settings.general")

    Choice {
      label: root.strings.t("settings.barText")
      value: root.config.barText
      options: ["always", "live", "never"].map(function(s) { return { value: s, label: root.strings.t("barText." + s) } })
      onPicked: function(v) { root.changed({ barText: v }) }
    }
    Switch { page: root; label: root.strings.t("settings.background"); key: "autoRefresh" }
  }

  component TeamTile: Rectangle {
    id: teamTile
    property string abbrev: ""
    height: Math.round(width * 0.72)
    radius: Math.min(Style.cornerRadius, Style.space(6))
    color: Qt.darker(Model.colorsFor(abbrev).p, 1.45)
    Image {
      anchors.centerIn: parent
      height: parent.height * 0.95; width: height * 1.5
      sourceSize.width: Math.round(width * 2); sourceSize.height: Math.round(height * 2)
      fillMode: Image.PreserveAspectFit
      asynchronous: true; mipmap: true
      source: root.feed ? root.feed.logo(teamTile.abbrev) : ""
    }
  }

  component Glyph: Text {
    id: glyph
    property bool dim: false
    signal clicked()
    width: Style.space(28); height: Style.space(28)
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    opacity: dim ? 0.2 : glyphMouse.containsMouse ? 1 : 0.7
    font.family: Style.font.family
    font.pixelSize: Style.font.subtitle
    MouseArea {
      id: glyphMouse
      anchors.fill: parent
      enabled: !glyph.dim
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: glyph.clicked()
    }
  }

}
