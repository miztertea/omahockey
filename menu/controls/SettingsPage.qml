import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib/Settings.js" as Settings

// A page of settings. It changes nothing itself: every edit goes out as
// changed(values), to be saved.
Column {
  id: page

  required property string name         // of the page
  required property var strings
  required property var feed
  readonly property var config: feed.config
  readonly property var defaults: Settings.read({})
  property Flickable scroller: null     // what it scrolls in
  signal changed(var values)

  // What the Defaults button puts back, and whether there's anything to.
  property var fresh: ({})
  property bool displaced: false        // something else on the page is
  readonly property bool altered: displaced
    || Object.keys(fresh).some(key => JSON.stringify(fresh[key]) !== JSON.stringify(config[key]))
  signal restored()
  function standard(keys) { return keys.reduce((all, key) => Object.assign(all, { [key]: defaults[key] }), {}) }

  // Questions on the left, and all their answers from here to the far end.
  readonly property real answersAt: Style.space(280)

  // Seconds, as "90 s", "5 min" or "1 h".
  function time(seconds) {
    const [unit, size] = seconds < 60 || seconds % 60 ? ["seconds", 1]
      : seconds < 3600 ? ["minutes", 60] : ["hours", 3600]
    return strings.t("unit." + unit).arg(Commons.I18n.formatNumber(seconds / size))
  }
  function timeOrOff(seconds) { return seconds ? time(seconds) : strings.t("option.off") }

  spacing: Style.space(16)

  Banner {
    id: banner
    feed: page.feed
    icon: Settings.PAGE_ICONS[page.name]
    title: page.strings.t("tab." + page.name)
    // Asks once more before it does it.
    TextButton {
      enabled: page.altered
      opacity: enabled ? 1 : 0.4
      foreground: banner.ink
      text: page.strings.t(sure.running ? "defaults.sure" : "defaults.reset")
      onClicked: {
        if (!sure.running) return sure.restart()
        sure.stop()
        page.changed(page.fresh)
        page.restored()
      }
      Timer { id: sure; interval: 4000 }
    }
  }
}
