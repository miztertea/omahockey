import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../lib/Demo.js" as Demo
import "../lib/Settings.js" as Settings
import "../scorebug"
import "controls"

// Which scorebug, how big, where, and when it shows. Like the settings, it only
// says what to change.
Column {
  id: root

  required property var strings
  required property var feed
  required property Flickable page      // what it scrolls in
  property real maxScale: 3
  readonly property var config: feed.config
  signal changed(var values)
  // The size slider on its way, then let go.
  signal sizing(real scale)
  signal sized()

  // For the pictures: a made-up game with the user's own teams in it.
  readonly property var sample: {
    const game = Demo.game("live"), [home = "CAR", away = home === "TOR" ? "MTL" : "TOR"] = config.teams
    game.home.abbrev = home
    game.away.abbrev = away
    return game
  }

  spacing: Style.space(22)

  Section {
    title: root.strings.t("scorebug.pick")
    about: root.strings.t("scorebug.pickAbout")
    Repeater {
      model: Object.keys(Settings.DESIGNS)
      delegate: DesignTile { width: root.width }
    }
  }

  Divider {}

  Section {
    title: root.strings.t("scorebug.place")

    Choice {
      label: root.strings.t("scorebug.size")
      options: ["small", "medium", "large", "custom"].map(value => ({ value, label: root.strings.t("size." + value) }))
      value: root.config.size
      // Custom starts out at the size it has now.
      onPicked: size => root.changed(size === "custom" ? { size, scale: Settings.sizeFactor(root.config) } : { size })
    }
    Column {
      visible: root.config.size === "custom"
      width: parent.width
      spacing: Style.space(4)
      ScaleSlider { width: parent.width }
      About { text: root.strings.t("scorebug.sizeAbout") }
    }
    Column {
      width: parent.width
      spacing: Style.space(4)
      Choice {
        label: root.strings.t("scorebug.edge")
        options: ["top", "bottom"].map(value => ({ value, label: root.strings.t("edge." + value) }))
        value: root.config.edge
        onPicked: edge => root.changed({ edge })
      }
      About { text: root.strings.t("scorebug.edgeAbout") }
    }
    Choice {
      visible: Quickshell.screens.length > 1
      label: root.strings.t("scorebug.monitor")
      options: [{ value: "", label: root.strings.t("monitor.focused") }]
        .concat(Array.from(Quickshell.screens).map(({ name }) => ({ value: name, label: name })))
      value: root.config.monitor
      onPicked: monitor => root.changed({ monitor })
    }
  }

  Divider {}

  Section {
    title: root.strings.t("scorebug.when")
    about: root.strings.t("scorebug.whenAbout")
    Repeater {
      model: ["showAtPuckDrop", "showGoals", "celebrateWins"]
      delegate: Switch {
        required property string modelData
        label: root.strings.t("scorebug." + modelData)
        checked: root.config[modelData]
        onToggled: on => root.changed({ [modelData]: on })
      }
    }
  }

  component DesignTile: Rectangle {
    id: tile
    required property string modelData
    readonly property bool on: root.config.style === modelData
    readonly property var fillFor: mouse.containsMouse ? Style.selectedFillFor : Style.normalFillFor

    height: words.height + picture.implicitHeight + Style.space(36)
    radius: Style.cornerRadius
    color: fillFor(Commons.Color.popups.text, Commons.Color.accent, Commons.Color.urgent)
    border.color: on ? Commons.Color.accent : Util.alpha(Commons.Color.popups.text, 0.15)
    border.width: on ? Math.max(2, Style.space(2)) : 1

    Item {
      id: words
      x: Style.space(12); y: Style.space(10)
      width: parent.width - 2 * x; height: Math.max(name.height, about.height)
      Label {
        id: name
        text: root.strings.t("design." + tile.modelData)
        color: tile.on ? Commons.Color.accent : Commons.Color.popups.text
        font.bold: true
      }
      Label {
        id: about
        anchors.left: name.right; anchors.leftMargin: Style.space(12)
        anchors.right: parent.right
        anchors.baseline: name.baseline
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        text: root.strings.t("designAbout." + tile.modelData)
        font.pixelSize: Style.font.caption
        opacity: 0.7
      }
    }
    ScoreBug {
      id: picture
      still: true
      design: tile.modelData
      // All to one scale, so their sizes compare.
      unit: (tile.width - Style.space(24)) / 640
      x: Math.round((tile.width - width) / 2)
      y: words.y + words.height + Style.space(14)
      strings: root.strings
      logoFor: root.feed.logo
      records: root.feed.records
      game: root.sample
      clockSeconds: root.sample.seconds
    }
    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.changed({ style: tile.modelData })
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
      onMoved: scale => root.sizing(snapped(scale))
      // Saved first, so it doesn't jump back in between.
      onReleased: scale => { root.changed({ size: "custom", scale: snapped(scale) }); root.sized() }
    }
    // The wheel is for the page when that scrolls: passing over the slider on
    // the way down shouldn't change the size.
    Item {
      anchors.fill: slider
      WheelScroll { flickable: root.page; enabled: root.page.interactive }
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
