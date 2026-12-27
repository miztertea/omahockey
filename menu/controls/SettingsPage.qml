import QtQuick
import qs.Commons
import "../../lib/Settings.js" as Settings

// A page of settings. It changes nothing itself: every edit goes out as
// changed(values), to be saved.
Column {
  id: page

  required property string name         // of the page
  required property var strings
  required property var feed
  readonly property var config: feed.config
  signal changed(var values)

  spacing: Style.space(12)

  Banner {
    feed: page.feed
    icon: Settings.PAGE_ICONS[page.name]
    title: page.strings.t("tab." + page.name)
    about: page.strings.t("pageAbout." + page.name)
  }
}
