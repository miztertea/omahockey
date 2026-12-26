import QtQuick
import qs.Commons

// A page of settings. It changes nothing itself: every edit goes out as
// changed(values), to be saved.
Column {
  required property var strings
  required property var feed
  readonly property var config: feed.config
  signal changed(var values)

  spacing: Style.space(22)
}
