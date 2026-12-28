import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/Settings.js" as Settings
import "../controls"

// The keybindings, fetching in the background, and what's kept on disk.
SettingsPage {
  id: root
  name: "general"

  readonly property var storage: feed.storage
  readonly property var used: storage.used ?? { pictures: 0, logos: 0, league: 0, free: 0 }
  readonly property real total: used.pictures + used.logos + used.league
  // The kinds of files, from the most to the least vivid.
  readonly property var kinds: [
    { key: "pictures", color: Commons.Color.accent },
    { key: "logos", color: Util.alpha(Commons.Color.accent, 0.6) },
    { key: "league", color: Util.alpha(Commons.Color.popups.text, 0.6) }
  ]
  signal leaving()                      // for the file manager
  property alias taken: keyBox.taken
  property alias asking: keyBox.asking
  readonly property Item catcher: keyBox.catcher

  function sized(bytes) {
    const unit = bytes >= 1e9 ? "gb" : bytes >= 1e6 ? "mb" : "kb", n = bytes / { gb: 1e9, mb: 1e6, kb: 1e3 }[unit]
    return strings.t("bytes." + unit).arg(Commons.I18n.formatNumber(n, unit === "mb" && n < 100 ? 1 : 0))
  }

  Component.onCompleted: storage.tidy()
  Connections {
    target: root.storage
    function onCleared() { justCleared.restart() }
  }
  Timer { id: justCleared; interval: 2000 }

  Section {
    title: root.strings.t("hotkeys.title")
    KeyBox { id: keyBox; page: root }
  }

  Section {
    title: root.strings.t("general.updates")
    Column {
      width: parent.width
      spacing: Style.space(4)
      Option { page: root; key: "autoRefresh" }
      About { text: root.strings.t("general.updatesAbout") }
    }
    Column {
      width: parent.width
      spacing: Style.space(4)
      Slide {
        id: delay
        readonly property int seconds: Math.round(liveValue)
        page: root; key: "delay"
        maximum: Settings.MAX_DELAY; step: 1
        value: root.config.delay; suggested: root.defaults.delay
        nameOf: value => root.time(Math.round(value))
        onReleased: value => root.changed({ delay: Math.round(value) })
      }
      About {
        text: root.strings.t(delay.seconds < Settings.STEADY ? "general.delayShort" : "general.delayAbout")
          .arg(Commons.I18n.formatNumber(Settings.STEADY))
      }
    }
  }

  Section {
    title: root.strings.t("general.every")
    about: root.strings.t("general.everyAbout")
    Repeater {
      model: Object.keys(Settings.EVERY)
      delegate: Steps {
        required property string modelData
        page: root; key: modelData; values: Settings.EVERY[modelData]
        labelOf: minutes => root.time(minutes * 60)
      }
    }
    About {
      property real now: Date.now()
      readonly property int lately: root.feed.traffic.sent.filter(at => at > now - 60000).length
      Timer { interval: 1000; repeat: true; running: true; onTriggered: parent.now = Date.now() }
      readonly property real bytes: root.feed.traffic.loads.filter(({ at }) => at > now - 3600000)
        .reduce((sum, load) => sum + load.bytes, 0)
      text: root.strings.t("general.traffic").arg(Commons.I18n.formatNumber(lately))
        .arg(Commons.I18n.formatNumber(root.feed.traffic.most)).arg(root.sized(bytes))
    }
  }

  Section {
    title: root.strings.t("general.cache")
    about: root.strings.t("general.cacheAbout")

    Column {
      width: parent.width
      spacing: Style.space(8)
      opacity: root.storage.used ? 1 : 0

      Item {
        width: parent.width; height: amount.height
        Label {
          id: amount
          text: root.sized(root.total)
          font.pixelSize: Style.font.title
          font.bold: true
        }
        Label {
          anchors.left: amount.right; anchors.leftMargin: Style.space(8)
          anchors.baseline: amount.baseline
          text: root.strings.t("general.cacheOf").arg(root.strings.t("cacheLimit." + root.config.cacheLimit))
          muted: true
        }
        Label {
          anchors.right: parent.right
          anchors.baseline: amount.baseline
          text: root.strings.t("general.diskFree").arg(root.sized(root.used.free))
          muted: true
        }
      }
      Meter { width: parent.width }
      Row {
        spacing: Style.space(18)
        Repeater { model: root.kinds; delegate: Kind {} }
      }
    }

    Steps { page: root; key: "cacheLimit"; values: Settings.CACHE_LIMITS }
    Steps { page: root; key: "cacheDays"; values: Settings.CACHE_DAYS }
    About { text: root.strings.t("general.cacheRules") }

    Row {
      anchors.right: parent.right
      spacing: Style.space(8)
      TextButton {
        text: root.strings.t("general.cacheView")
        onClicked: { Util.execArgv(["xdg-open", root.storage.cacheDir]); root.leaving() }
      }
      TextButton {
        text: root.strings.t(justCleared.running ? "general.cacheCleared" : "general.cacheClear")
        onClicked: root.storage.clear()
      }
    }
  }

  // How full it is, by kind.
  component Meter: Rectangle {
    id: meter
    height: Style.space(10)
    radius: Style.cornerRadius
    color: Util.alpha(Commons.Color.popups.text, 0.1)
    clip: true
    Row {
      Repeater {
        model: root.kinds
        delegate: Rectangle {
          required property var modelData
          readonly property real part: root.used[modelData.key] / Math.max(root.config.cacheLimit * 1e6, root.total)
          width: part > 0 ? Math.max(Style.space(2), Math.round(meter.width * part)) : 0
          height: meter.height
          color: modelData.color
          Behavior on width { EaseOut {} }
        }
      }
    }
  }

  component Kind: Row {
    id: kind
    required property var modelData
    spacing: Style.space(6)
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(8); height: width
      radius: Math.min(Style.cornerRadius, width / 2)
      color: kind.modelData.color
    }
    Label {
      text: root.strings.t("cacheKind." + kind.modelData.key)
      font.pixelSize: Style.font.caption
      muted: true
    }
    Label { text: root.sized(root.used[kind.modelData.key]); font.pixelSize: Style.font.caption }
  }
}
