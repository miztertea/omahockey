import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model
import "League.js" as League

// The card's second tab. It changes nothing itself: every edit goes out as
// changed(values), to be saved.
Column {
  id: root

  property var strings: null
  property var feed: null
  signal changed(var values)
  // The slider on its way, then let go.
  signal sizing(real scale)
  signal sized()

  readonly property var config: feed ? feed.config : League.readSettings(null)
  property real maxScale: 3
  // What it scrolls in.
  property Flickable page: null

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
    title: root.strings.t("settings.scorebug")
    about: root.strings.t("settings.scorebugAbout")

    Switch { label: root.strings.t("settings.puckDrop"); key: "showAtPuckDrop" }
    Switch { label: root.strings.t("settings.goals"); key: "showGoals" }
    Switch { label: root.strings.t("settings.wins"); key: "celebrateWins" }
    Choice {
      label: root.strings.t("settings.size")
      value: root.config.size
      options: ["small", "medium", "large", "custom"].map(function(s) { return { value: s, label: root.strings.t("size." + s) } })
      // Custom starts out at the size it has now.
      onPicked: function(v) { root.changed(v === "custom" ? { size: v, scale: League.sizeFactor(root.config) } : { size: v }) }
    }
    Column {
      visible: root.config.size === "custom"
      width: parent.width
      spacing: Style.space(4)
      Item {
        width: parent.width
        height: Style.space(28)
        PanelSlider {
          id: slider
          function snapped(v) { return Math.round(v * 20) / 20 }
          anchors.left: parent.left; anchors.right: percent.left
          anchors.verticalCenter: parent.verticalCenter
          height: parent.height
          trackColor: Util.alpha(Commons.Color.popups.text, 0.2)
          fillColor: Commons.Color.accent
          knobColor: Commons.Color.popups.text
          minimum: 0.5; maximum: Math.max(root.maxScale, root.config.scale); step: 0.05
          value: root.config.scale
          onMoved: function(v) { root.sizing(snapped(v)) }
          // Saved first, so it doesn't jump back in between.
          onReleased: function(v) { root.changed({ size: "custom", scale: snapped(v) }); root.sized() }
        }
        // The wheel is for the page when that scrolls: passing over the
        // slider on the way down shouldn't change the size.
        Item {
          anchors.fill: slider
          WheelScroll { flickable: root.page; enabled: !!root.page && root.page.interactive }
        }
        Label {
          id: percent
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(52)
          horizontalAlignment: Text.AlignRight
          text: root.strings.t("percent").arg(Commons.I18n.formatNumber(Math.round((slider.dragging ? slider.snapped(slider.liveValue) : root.config.scale) * 100)))
        }
      }
      About { text: root.strings.t("settings.sizeAbout") }
    }
    Choice {
      visible: Quickshell.screens.length > 1
      label: root.strings.t("settings.monitor")
      value: root.config.monitor
      options: [{ value: "", label: root.strings.t("monitor.focused") }].concat(
        Array.from(Quickshell.screens).map(function(s) { return { value: s.name, label: s.name } }))
      onPicked: function(v) { root.changed({ monitor: v }) }
    }
  }

  PanelSeparator { foreground: Commons.Color.popups.text }

  Section {
    title: root.strings.t("settings.notifications")
    about: root.strings.t("settings.notificationsAbout")

    Switch { label: root.strings.t("settings.notify"); key: "notifications" }
    Column {
      visible: root.config.notifications
      x: Style.space(16)
      width: parent.width - x
      spacing: parent.spacing
      Switch { label: root.strings.t("settings.notifySoon"); key: "notifySoon" }
      Switch { label: root.strings.t("settings.notifyStart"); key: "notifyStart" }
      Switch { label: root.strings.t("settings.notifyGoals"); key: "notifyGoals" }
      Switch { label: root.strings.t("settings.notifyAgainst"); key: "notifyAgainst" }
      Switch { label: root.strings.t("settings.notifyFinal"); key: "notifyFinal" }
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
    Switch { label: root.strings.t("settings.background"); key: "autoRefresh" }
  }

  component Section: Column {
    id: section
    property string title: ""
    property string about: ""
    width: root.width
    spacing: Style.space(12)
    Column {
      width: parent.width
      spacing: Style.space(4)
      Heading { text: section.title }
      About { visible: section.about !== ""; text: section.about }
    }
  }

  component About: Label {
    width: parent.width
    wrapMode: Text.WordWrap
    opacity: 0.7
    font.pixelSize: Style.font.caption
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

  component Heading: PanelSectionHeader {
    foreground: Commons.Color.popups.text
    color: Commons.Color.accent
    fontSize: Style.font.body
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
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

  component Switch: Item {
    id: line
    property string label: ""
    property string key: ""
    function flip() { var v = {}; v[key] = !root.config[key]; root.changed(v) }
    width: parent.width
    height: Style.space(28)
    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: line.label
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: line.flip() }
    ToggleSwitch {
      anchors.right: parent.right
      // Its hover ring reaches past the switch: line up the switch itself.
      anchors.rightMargin: -Math.round((implicitWidth - trackWidth) / 2)
      anchors.verticalCenter: parent.verticalCenter
      foreground: Commons.Color.popups.text
      checked: root.config[line.key] === true
      onToggled: line.flip()
    }
  }

  component Choice: Item {
    id: choice
    property string label: ""
    property string value: ""
    property var options: []
    signal picked(string value)
    width: parent.width
    height: chips.implicitHeight
    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: choice.label
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    ButtonGroup {
      id: chips
      anchors.right: parent.right
      spacing: Style.space(4)
      foreground: Commons.Color.popups.text
      background: Commons.Color.popups.background
      options: choice.options
      value: choice.value
      onChanged: function(v) { choice.picked(v) }
    }
  }
}
