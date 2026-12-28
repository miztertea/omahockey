import QtQuick
import qs.Commons
import "../../lib/Settings.js" as Settings

// What somebody is told: the desktop, or a webhook.
Column {
  id: notices

  required property var page            // a SettingsPage, or see HookBox.qml

  width: parent.width
  spacing: Style.space(12)

  Steps {
    page: notices.page; key: "notifySoon"; values: Settings.MINUTES_BEFORE
    labelOf: minutes => notices.page.timeOrOff(minutes * 60)
  }
  Chips {
    page: notices.page
    columns: 5
    icons: ({
      notifyStart: "\u{F0879}", notifyPeriod: "\u{F051F}", notifyBreak: "\u{F0176}",
      notifyOvertime: "\u{F051B}", notifyShootout: "\u{F08C9}",
      notifyGoals: "\u{F078F}", notifyAgainst: "\u{F0ECD}", notifyHatTrick: "\u{F0BA4}",
      notifyMilestone: "\u{F04CE}", notifyFinal: "\u{F023C}",
      notifyPowerPlay: "\u{F140B}", notifyKill: "\u{F0499}", notifyPulled: "\u{F0A48}",
      notifyFight: "\u{F0B65}", notifyOff: "\u{F0A31}"
    })
  }
}
