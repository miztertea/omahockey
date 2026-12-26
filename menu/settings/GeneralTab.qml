import QtQuick
import qs.Commons
import "../controls"

// What belongs to no other page.
SettingsPage {
  id: root

  Section {
    title: root.strings.t("general.bar")
    Choice {
      label: root.strings.t("general.barText")
      options: ["always", "live", "never"].map(value => ({ value, label: root.strings.t("barText." + value) }))
      value: root.config.barText
      onPicked: barText => root.changed({ barText })
    }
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
