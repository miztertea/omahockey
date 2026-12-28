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
  fresh: standard(["style", "size", "scale", "x", "edge", "monitor", "fullscreen", "show", "upFor", "finalHold"]
    .concat(Settings.MOMENTS))

  property real maxScale: 3
  property bool demoing: false
  signal demo(string name)
  // The size or the offset on its way, then let go.
  signal sizing(real scale)
  signal placing(real x)
  signal settled()

  // For the pictures: a made-up game with the user's own teams in it.
  readonly property var sample: Demo.sample(config.teams)
  property real trying: 0               // the size on the slider, while it moves
  property var tryingX: null            // and the offset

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
    Slide {
      function snapped(scale) { return Math.round(scale * 20) / 20 }
      page: root; key: "size"
      minimum: 0.5; maximum: Math.max(root.maxScale, value); step: 0.05
      value: Settings.sizeFactor(root.config); suggested: Settings.sizeFactor(root.defaults)
      nameOf: scale => root.strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(snapped(scale) * 100)))
      onMoved: scale => { root.trying = snapped(scale); root.sizing(root.trying) }
      // Saved first, so it doesn't jump back in between.
      onReleased: scale => { root.changed({ size: "custom", scale: snapped(scale) }); root.trying = 0; root.settled() }
    }
    Slide {
      function snapped(x) { return Math.round(x * 20) / 20 }
      page: root; key: "x"
      minimum: -1; maximum: 1; step: 0.05
      centered: true
      value: root.config.x; suggested: root.defaults.x
      nameOf: x => {
        const share = Math.round(snapped(x) * 100)
        if (!share) return root.strings.t("offset.center")
        return root.strings.t(share < 0 ? "offset.left" : "offset.right")
          .arg(Commons.I18n.formatNumber(Math.abs(share)))
      }
      onMoved: x => { root.tryingX = snapped(x); root.placing(root.tryingX) }
      onReleased: x => { root.changed({ x: snapped(x) }); root.tryingX = null; root.settled() }
    }
    Choice { page: root; key: "edge"; values: Settings.EDGES }
    Choice {
      visible: Quickshell.screens.length > 1
      page: root; key: "monitor"; values: [""].concat(Array.from(Quickshell.screens).map(({ name }) => name))
      nameOf: name => name || root.strings.t("scorebug.anyMonitor")
    }
    Option { page: root; key: "fullscreen"; values: Settings.FULLSCREEN }
  }

  Section {
    title: root.strings.t("scorebug.show")
    about: root.config.favorites.length ? "" : root.strings.t("teams.noBell")
    Segments {
      width: parent.width; height: Style.space(40)
      stretch: true
      options: Settings.SHOW.map(value => ({ value, label: root.strings.t("show." + value) }))
      value: root.config.show
      onPicked: show => root.changed({ show })
    }
    Chips {
      visible: root.config.show === "moments"
      page: root
      icons: ({
        upStart: "\u{F0879}", upPeriod: "\u{F051F}", upPowerPlay: "\u{F140B}",
        upGoals: "\u{F078F}", upAgainst: "\u{F0ECD}", upMilestone: "\u{F04CE}",
        upOvertime: "\u{F051B}", upWin: "\u{F0538}", upLoss: "\u{F0DA4}"
      })
    }
    Steps {
      visible: root.config.show === "moments"
      page: root; key: "upFor"; values: Settings.UP_FOR; labelOf: root.time
    }
    Steps { page: root; key: "finalHold"; values: Settings.FINAL_HOLDS; labelOf: root.time }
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
      x: (screen.width - width) / 2
        + (root.tryingX ?? root.config.x) * Math.max(0, (screen.width - width * scale) / 2 - Style.space(8))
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
}
