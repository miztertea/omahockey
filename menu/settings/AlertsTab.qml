import QtQuick
import qs.Commons
import "../controls"

// What a starred team's game sets off: the scorebug coming up, and desktop
// notifications.
SettingsPage {
  id: root

  readonly property bool starred: config.favorites.length > 0

  Section {
    title: root.strings.t("alerts.screen")
    about: root.strings.t(root.starred ? "alerts.screenAbout" : "alerts.nobody")
    Repeater {
      model: ["showAtPuckDrop", "showGoals", "celebrateWins"]
      delegate: Option { required property string modelData; page: root; key: modelData }
    }
  }

  Divider {}

  Section {
    title: root.strings.t("alerts.desktop")
    about: root.strings.t("alerts.desktopAbout")
    Option { page: root; key: "notifications" }
    Column {
      visible: root.config.notifications
      x: Style.space(16)
      width: parent.width - x
      spacing: parent.spacing
      Repeater {
        model: ["notifySoon", "notifyStart", "notifyGoals", "notifyAgainst", "notifyFinal"]
        delegate: Option { required property string modelData; page: root; key: modelData }
      }
    }
  }
}
