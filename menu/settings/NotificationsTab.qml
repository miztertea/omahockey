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
    Repeater {
      model: ["notifyStart", "notifyGoals", "notifyAgainst", "notifyOvertime", "notifyFinal"]
      delegate: Option { required property string modelData; page: root; key: modelData }
    }
  }
}
