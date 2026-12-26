import QtQuick
import qs.Commons
import "../../lib/Settings.js" as Settings
import "../controls"

// What to be told about.
SettingsPage {
  id: root

  Section {
    title: root.strings.t("notifications.title")
    about: root.strings.t(root.config.favorites.length ? "notifications.about" : "teams.noBell")
    Option { page: root; key: "notifications" }
  }

  Divider { visible: root.config.notifications }

  Section {
    visible: root.config.notifications
    title: root.strings.t("notifications.kinds")
    Choice { page: root; key: "notifySoon"; values: Settings.MINUTES_BEFORE }
    Chips { page: root; keys: ["notifyStart", "notifyGoals", "notifyAgainst", "notifyOvertime", "notifyFinal"] }
  }

  Divider {}

  Section {
    title: root.strings.t("notifications.updates")
    Column {
      width: parent.width
      spacing: Style.space(4)
      Option { page: root; key: "autoRefresh" }
      About { text: root.strings.t("notifications.updatesAbout") }
    }
  }
}
