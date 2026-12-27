import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib"
import "../../lib/Demo.js" as Demo
import "../../lib/Settings.js" as Settings
import "../../scorebug"
import "../controls"

// What the scorebug looks like, where it goes, and when it's there.
SettingsPage {
  id: root
  name: "scorebug"

  required property Flickable scroller      // what it scrolls in
  property real maxScale: 3
  property bool demoing: false
  signal demo(string name)
  // The size slider on its way, then let go.
  signal sizing(real scale)
  signal sized()

  // For the pictures: a made-up game with the user's own teams in it.
  readonly property var sample: Demo.sample(config.teams)
  property real trying: 0               // the size on the slider, while it moves

  Section {
    title: root.strings.t("scorebug.design")
    Onscreen {}
    Grid {
      id: tiles
      width: parent.width
      columns: 3
      spacing: Style.space(10)
      Repeater {
        model: Object.keys(Settings.DESIGNS)
        delegate: DesignTile { width: (tiles.width - 2 * tiles.spacing) / 3 }
      }
    }
    Item {
      width: parent.width; height: demos.height
      Label { text: root.strings.t("demo.title"); anchors.verticalCenter: parent.verticalCenter }
      Row {
        id: demos
        anchors.right: parent.right
        spacing: Style.space(8)
        Repeater {
          model: root.demoing ? ["off"] : ["game", "panel"]
          delegate: TextButton {
            required property string modelData
            iconText: modelData === "off" ? "\u{F04DB}" : modelData === "game" ? "\u{F040A}" : "\u{F0B77}"
            text: root.strings.t("demo." + modelData)
            onClicked: root.demo(modelData)
          }
        }
      }
    }
  }

  Section {
    title: root.strings.t("scorebug.place")
    Choice {
      page: root; key: "size"; values: Object.keys(Settings.SIZES).concat("custom")
      // Custom starts out at the size it has now.
      changeFor: size => size === "custom" ? { size, scale: Settings.sizeFactor(root.config) } : { size }
    }
    ScaleSlider { visible: root.config.size === "custom"; width: parent.width }
    Choice { page: root; key: "edge"; values: Settings.EDGES }
    Choice {
      visible: Quickshell.screens.length > 1
      page: root; key: "monitor"; values: [""].concat(Array.from(Quickshell.screens).map(({ name }) => name))
      nameOf: name => name || root.strings.t("scorebug.anyMonitor")
    }
    About { text: root.strings.t("scorebug.placeAbout") }
  }

  Section {
    title: root.strings.t("scorebug.when")
    Column {
      width: parent.width
      spacing: Style.space(4)
      Choice { page: root; key: "show"; values: Settings.SHOW }
      About { text: root.strings.t(root.config.favorites.length ? "showAbout." + root.config.show : "teams.noBell") }
    }
    Choice { page: root; key: "finalHold"; values: Settings.FINAL_HOLDS }
    Choice { page: root; key: "fullscreen"; values: Settings.FULLSCREEN }
  }

  // Where it goes on the screen, larger than life next to it.
  component Onscreen: Stage {
    id: screen
    readonly property real barH: Style.space(12)
    height: Style.space(168)
    Rectangle {
      width: parent.width; height: screen.barH
      color: Commons.Color.bar.background
      Row {
        anchors.centerIn: parent
        spacing: Style.space(5)
        Repeater {
          model: [26, 8, 34]
          delegate: Rectangle {
            required property int modelData
            width: Style.space(modelData); height: Style.space(3)
            color: Util.alpha(Commons.Color.bar.text, 0.6)
          }
        }
      }
    }
    ScoreBug {
      low: root.config.edge === "bottom"
      readonly property real factor: root.trying || Settings.sizeFactor(root.config)
      still: true
      design: root.config.style
      unit: Style.space(100) / 100 * 0.62
      scale: Math.min(factor, (screen.width - Style.space(20)) / width)
      x: (screen.width - width) / 2 + root.config.x * Math.max(0, (screen.width - width * scale) / 2 - Style.space(8))
      y: (low ? screen.height - height * scale - Style.space(8) : screen.barH + Style.space(8))
        - height * (1 - scale) / 2
      Behavior on y { EaseOut { ms: 260 } }
      Behavior on scale { EaseOut { ms: 180 } }
      strings: root.strings
      kitFor: root.feed.kit
      records: root.feed.records
      game: root.sample
      clockSeconds: root.sample.seconds
    }
  }

  component DesignTile: Tile {
    id: tile
    required property string modelData
    on: root.config.style === modelData
    onClicked: root.changed({ style: modelData })

    height: Style.space(82)

    Label {
      id: name
      x: Style.space(10); y: Style.space(8)
      text: root.strings.t("design." + tile.modelData)
      font.bold: true
    }
    ScoreBug {
      id: picture
      still: true
      design: tile.modelData
      // All to one scale, so their sizes compare, but for those too wide for it.
      unit: (tile.width - Style.space(12)) / 440
      scale: Math.min(1, (tile.width - Style.space(14)) / width)
      x: Math.round((tile.width - width) / 2)
      y: Math.round((name.y + name.height + tile.height - height) / 2)
      strings: root.strings
      kitFor: root.feed.kit
      records: root.feed.records
      game: root.sample
      clockSeconds: root.sample.seconds
    }
  }

  component ScaleSlider: Item {
    height: Style.space(28)
    PanelSlider {
      id: slider
      function snapped(scale) { return Math.round(scale * 20) / 20 }
      anchors.left: parent.left; anchors.right: percent.left
      anchors.verticalCenter: parent.verticalCenter
      height: parent.height
      trackColor: Util.alpha(Commons.Color.popups.text, 0.2)
      fillColor: Commons.Color.accent
      knobColor: Commons.Color.popups.text
      minimum: 0.5; maximum: Math.max(root.maxScale, root.config.scale); step: 0.05
      value: root.config.scale
      onMoved: scale => { root.trying = snapped(scale); root.sizing(root.trying) }
      // Saved first, so it doesn't jump back in between.
      onReleased: scale => { root.changed({ size: "custom", scale: snapped(scale) }); root.trying = 0; root.sized() }
    }
    // The wheel is for the page when that scrolls: passing over the slider on
    // the way down shouldn't change the size.
    Item {
      anchors.fill: slider
      WheelScroll { flickable: root.scroller; enabled: root.scroller.interactive }
    }
    Label {
      id: percent
      readonly property real shownScale: slider.dragging ? slider.snapped(slider.liveValue) : root.config.scale
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(52)
      horizontalAlignment: Text.AlignRight
      text: root.strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(shownScale * 100)))
    }
  }
}
