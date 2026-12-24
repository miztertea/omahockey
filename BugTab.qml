import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "card"
import "League.js" as League
import "Demo.js" as Demo

// The card's second tab: which scorebug, how big, and when it shows. Like the
// settings, it only says what to change.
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

  // The pictures: a made-up game with the user's own team in it.
  readonly property var sample: {
    var g = Demo.game("live")
    var mine = config.teams[0] || "CAR"
    g.home.abbrev = mine
    g.away.abbrev = config.teams[1] || (mine === "TOR" ? "MTL" : "TOR")
    return g
  }

  spacing: Style.space(22)

  Section {
    title: root.strings.t("bugs.title")
    about: root.strings.t("bugs.about")

    Repeater {
      model: Object.keys(League.STYLES)
      delegate: Rectangle {
        id: tile
        required property string modelData
        readonly property bool on: root.config.style === modelData
        width: parent ? parent.width : 0
        height: words.height + picture.implicitHeight + Style.space(36)
        radius: Style.cornerRadius
        color: tileMouse.containsMouse
          ? Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent, Commons.Color.urgent)
          : Style.normalFillFor(Commons.Color.popups.text, Commons.Color.accent, Commons.Color.urgent)
        border.color: on ? Commons.Color.accent : Util.alpha(Commons.Color.popups.text, 0.15)
        border.width: on ? Math.max(2, Style.space(2)) : 1
        Item {
          id: words
          x: Style.space(12); y: Style.space(10)
          width: parent.width - 2 * x; height: Math.max(name.height, line.height)
          Label { id: name; text: root.strings.t("bug." + tile.modelData); font.bold: true; color: tile.on ? Commons.Color.accent : Commons.Color.popups.text }
          Label {
            id: line
            anchors.right: parent.right; anchors.left: name.right; anchors.leftMargin: Style.space(12)
            anchors.baseline: name.baseline
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideRight
            text: root.strings.t("bugAbout." + tile.modelData)
            font.pixelSize: Style.font.caption; opacity: 0.7
          }
        }
        // All to one scale, so their sizes compare.
        ScoreBug {
          id: picture
          still: true
          look: tile.modelData
          unit: (tile.width - Style.space(24)) / 640
          x: Math.round((tile.width - width) / 2)
          y: words.y + words.height + Style.space(14)
          strings: root.strings
          records: root.feed ? root.feed.records : ({})
          logoFor: function(abbrev) { return root.feed ? root.feed.logo(abbrev) : "" }
          game: root.sample
          clockSeconds: root.sample.seconds
        }
        MouseArea {
          id: tileMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.changed({ style: tile.modelData })
        }
      }
    }
  }

  PanelSeparator { foreground: Commons.Color.popups.text }

  Section {
    title: root.strings.t("bugs.place")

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
    Column {
      width: parent.width
      spacing: Style.space(4)
      Choice {
        label: root.strings.t("settings.edge")
        value: root.config.edge
        options: ["top", "bottom"].map(function(s) { return { value: s, label: root.strings.t("edge." + s) } })
        onPicked: function(v) { root.changed({ edge: v }) }
      }
      About { text: root.strings.t("settings.edgeAbout") }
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
    title: root.strings.t("bugs.when")
    about: root.strings.t("settings.scorebugAbout")

    Switch { page: root; label: root.strings.t("settings.puckDrop"); key: "showAtPuckDrop" }
    Switch { page: root; label: root.strings.t("settings.goals"); key: "showGoals" }
    Switch { page: root; label: root.strings.t("settings.wins"); key: "celebrateWins" }
  }
}
