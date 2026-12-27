import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../controls"

// Fetching in the background, and what's kept on disk.
SettingsPage {
  id: root

  readonly property var storage: feed.storage
  signal leaving()                      // for the file manager

  // Measured now, and again as things come in.
  readonly property var kept: [feed.album.saved, feed.savedLogos]
  onKeptChanged: storage.measure()
  Connections {
    target: root.storage
    function onCleared() { justCleared.restart() }
  }
  Timer { id: justCleared; interval: 2000 }

  Section {
    title: root.strings.t("general.updates")
    Column {
      width: parent.width
      spacing: Style.space(4)
      Option { page: root; key: "autoRefresh" }
      About { text: root.strings.t("general.updatesAbout") }
    }
  }

  Divider {}

  Section {
    title: root.strings.t("general.cache")
    about: root.strings.t("general.cacheAbout")
    Item {
      width: parent.width; height: buttons.height
      Label {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.storage.bytes >= 0
        text: root.strings.t("general.cacheSize").arg(Commons.I18n.formatNumber(root.storage.bytes / 1e6, 1))
      }
      Row {
        id: buttons
        anchors.right: parent.right
        spacing: Style.space(8)
        CacheButton {
          text: root.strings.t("general.cacheView")
          onClicked: { Util.execArgv(["xdg-open", root.storage.cacheDir]); root.leaving() }
        }
        CacheButton {
          text: root.strings.t(justCleared.running ? "general.cacheCleared" : "general.cacheClear")
          onClicked: root.storage.clear()
        }
      }
    }
  }

  component CacheButton: Button {
    bordered: true
    foreground: Commons.Color.popups.text
  }
}
