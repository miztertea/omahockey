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
  property Flickable scroller: null     // what it scrolls in
  signal changed(var values)

  // Questions on the left, and all their answers from here to the far end.
  readonly property real answersAt: Style.space(180)

  // Seconds, as "90 s", "5 min" or "1 h".
  function time(seconds) {
    const [unit, size] = seconds < 60 || seconds % 60 ? ["seconds", 1]
      : seconds < 3600 ? ["minutes", 60] : ["hours", 3600]
    return strings.t("unit." + unit).arg(Commons.I18n.formatNumber(seconds / size))
  }
  function timeOrOff(seconds) { return seconds ? time(seconds) : strings.t("option.off") }

  spacing: Style.space(12)

  Banner {
    feed: page.feed
    icon: Settings.PAGE_ICONS[page.name]
    title: page.strings.t("tab." + page.name)
    about: page.strings.t("pageAbout." + page.name)
  }
}
