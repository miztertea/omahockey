import QtQuick
import qs.Commons
import "../../lib/Settings.js" as Settings
import "../controls"

// What belongs to no other page.
SettingsPage {
  id: root

  Section {
    title: root.strings.t("general.bar")
    Choice { page: root; key: "barLive"; values: Settings.BAR_LIVE }
    Choice { page: root; key: "barNext"; values: Settings.BAR_NEXT }
  }

  Divider {}

  Section {
    title: root.strings.t("general.updates")
    Column {
      width: parent.width
      spacing: Style.space(4)
      Option { page: root; key: "autoRefresh" }
      About { text: root.strings.t("general.updatesAbout") }
    }
  }
}
