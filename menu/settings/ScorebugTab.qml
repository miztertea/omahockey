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

  required property Flickable scroller      // what it scrolls in
  property real maxScale: 3
  property bool demoing: false
  signal demo(string name)
  // The size slider on its way, then let go.
  signal sizing(real scale)
  signal sized()

  // For the pictures: a made-up game with the user's own teams in it.
  readonly property var sample: Demo.sample(config.teams)

  Section {
    title: root.strings.t("scorebug.design")
    Grid {
      id: tiles
      width: parent.width
      columns: 2
      spacing: Style.space(10)
      Repeater {
        model: Object.keys(Settings.DESIGNS)
        delegate: DesignTile { width: (tiles.width - tiles.spacing) / 2 }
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
            text: root.strings.t("demo." + modelData)
            onClicked: root.demo(modelData)
          }
        }
      }
    }
  }

  Divider {}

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

  Divider {}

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

  component DesignTile: Rectangle {
    id: tile
    required property string modelData
    readonly property bool on: root.config.style === modelData
    readonly property var fillFor: mouse.containsMouse ? Style.selectedFillFor : Style.normalFillFor

    height: Style.space(98)
    radius: Style.cornerRadius
    color: fillFor(Commons.Color.popups.text, Commons.Color.accent, Commons.Color.urgent)
    border.color: on ? Commons.Color.accent : Util.alpha(Commons.Color.popups.text, 0.15)
    border.width: on ? Math.max(2, Style.space(2)) : 1

    Label {
      id: name
      x: Style.space(10); y: Style.space(8)
      text: root.strings.t("design." + tile.modelData)
      color: tile.on ? Commons.Color.accent : Commons.Color.popups.text
      font.bold: true
    }
    ScoreBug {
      id: picture
      still: true
      design: tile.modelData
      // All to one scale, so their sizes compare, but for those too wide for it.
      unit: (tile.width - Style.space(16)) / 460
      scale: Math.min(1, (tile.width - Style.space(20)) / width)
      x: Math.round((tile.width - width) / 2)
      y: Math.round((name.y + name.height + tile.height - height) / 2)
      strings: root.strings
      kitFor: root.feed.kit
      records: root.feed.records
      game: root.sample
      clockSeconds: root.sample.seconds
    }
    ClickArea { id: mouse; onClicked: root.changed({ style: tile.modelData }) }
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
      onMoved: scale => root.sizing(snapped(scale))
      // Saved first, so it doesn't jump back in between.
      onReleased: scale => { root.changed({ size: "custom", scale: snapped(scale) }); root.sized() }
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
