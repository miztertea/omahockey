import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../data/Usage.js" as Usage
import "../../lib/Settings.js" as Settings
import "../controls"

// Fetching in the background and what that takes, what's kept on disk, and the
// keybindings.
SettingsPage {
  id: root
  name: "general"

  property alias taken: keyBox.taken
  property alias asking: keyBox.asking
  readonly property Item catcher: keyBox.catcher
  readonly property var storage: feed.storage
  signal leaving()                      // for the file manager

  Component.onCompleted: storage.tidy()
  Connections {
    target: root.storage
    function onCleared() { justCleared.restart() }
  }
  Timer { id: justCleared; interval: 2000 }

  // The theme has few colors: each in a few strengths.
  function shade(color, strength) { return Util.alpha(color, strength) }
  readonly property color accent: Commons.Color.accent
  readonly property color warning: Commons.Color.warning
  readonly property color ink: Commons.Color.popups.text

  function sized(bytes) {
    const unit = bytes >= 1e9 ? "gb" : bytes >= 1e6 ? "mb" : "kb", n = bytes / { gb: 1e9, mb: 1e6, kb: 1e3 }[unit]
    return strings.t("bytes." + unit).arg(Commons.I18n.formatNumber(n, unit === "mb" && n < 100 ? 1 : 0))
  }
  // [{ key, amount, color }, ...], for a Breakdown.
  function named(group, parts) {
    return parts.map(({ key, amount, color }) =>
      ({ label: strings.t(group + key), amount, text: sized(amount), color }))
  }

  Section {
    title: root.strings.t("general.refresh")
    Option { page: root; key: "autoRefresh" }
    Column {
      visible: root.config.autoRefresh
      width: parent.width
      spacing: Style.space(12)
      Slide {
        page: root; key: "delay"
        maximum: Settings.MAX_DELAY; step: 1
        value: root.config.delay; suggested: root.defaults.delay
        nameOf: value => root.time(Math.round(value))
        onReleased: value => root.changed({ delay: Math.round(value) })
      }
      Repeater {
        model: Object.keys(Settings.EVERY)
        delegate: Steps {
          required property string modelData
          page: root; key: modelData; values: Settings.EVERY[modelData]
          labelOf: minutes => root.time(minutes * 60)
        }
      }
      Heading { text: root.strings.t("general.network") }
      Network {}
    }
  }

  Section {
    title: root.strings.t("general.cache")
    corner: Row {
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
    Cache {}
    Steps { page: root; key: "cacheLimit"; values: Settings.CACHE_LIMITS }
    Steps { page: root; key: "cacheDays"; values: Settings.CACHE_DAYS }
  }

  Section {
    title: root.strings.t("hotkeys.title")
    KeyBox { id: keyBox; page: root }
  }

  // An amount, what goes with it, and something at the far end.
  component Amount: Item {
    id: amount
    property alias text: number.text
    property alias more: more.text
    property alias end: end.text
    width: parent.width; height: number.height
    Label { id: number; font.pixelSize: Style.font.title; font.bold: true }
    Label {
      id: more
      anchors { left: number.right; leftMargin: Style.space(8); baseline: number.baseline }
      muted: true
    }
    Label {
      id: end
      anchors { right: parent.right; baseline: number.baseline }
      muted: true
    }
  }

  component Network: Column {
    id: network
    property int hours: 1
    property real now: Date.now()
    readonly property var traffic: root.feed.traffic
    readonly property var used: Usage.sum(traffic.log, now - hours * 3600000)
    // Not since before it was counting.
    readonly property real minutes: Math.max(1, Math.min(hours * 60, (now - traffic.since) / 60000))
    width: parent.width
    spacing: Style.space(12)

    Timer { interval: 5000; repeat: true; running: network.visible; onTriggered: network.now = Date.now() }

    Segments {
      width: parent.width
      stretch: true
      options: [1, 24].map(hours => ({ value: String(hours), label: root.strings.t("hours." + hours) }))
      value: String(network.hours)
      onPicked: hours => network.hours = Number(hours)
    }
    Amount {
      text: root.sized(network.used.bytes)
      more: root.strings.tn("network.requests", network.used.requests)
        .arg(Commons.I18n.formatNumber(network.used.requests))
      end: root.strings.t("network.average")
        .arg(Commons.I18n.formatNumber(network.used.requests / network.minutes, 1))
    }
    Breakdown {
      whole: network.used.bytes
      parts: root.named("network.", [
        { key: "live", color: root.accent }, { key: "stats", color: root.shade(root.accent, 0.5) },
        { key: "videos", color: root.warning }, { key: "schedule", color: root.shade(root.warning, 0.5) },
        { key: "standings", color: root.shade(root.ink, 0.85) }, { key: "pages", color: root.shade(root.ink, 0.5) },
        { key: "pictures", color: root.shade(root.ink, 0.25) }
      ].map(part => Object.assign(part, { amount: network.used.kinds[part.key] })))
    }
  }

  component Cache: Column {
    id: cache
    readonly property var used: root.storage.used ?? { pictures: 0, logos: 0, league: 0, free: 0 }
    readonly property real total: used.pictures + used.logos + used.league
    width: parent.width
    spacing: Style.space(12)
    opacity: root.storage.used ? 1 : 0

    Amount {
      text: root.sized(cache.total)
      more: root.strings.t("general.cacheOf").arg(root.strings.t("cacheLimit." + root.config.cacheLimit))
      end: root.strings.t("general.diskFree").arg(root.sized(cache.used.free))
    }
    Breakdown {
      whole: Math.max(root.config.cacheLimit * 1e6, cache.total)
      parts: root.named("cacheKind.", [
        { key: "pictures", color: root.accent }, { key: "logos", color: root.shade(root.accent, 0.6) },
        { key: "league", color: root.shade(root.ink, 0.6) }
      ].map(part => Object.assign(part, { amount: cache.used[part.key] })))
    }
  }
}
