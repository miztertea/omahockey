import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/Settings.js" as Settings
import "../controls"

// What to be told about, and what that looks like.
SettingsPage {
  id: root
  name: "notifications"

  required property var words           // see Notifier
  property string shown: "goal"         // the kind that's up

  readonly property var kinds: ({
    notifySoon: "soon", notifyStart: "start", notifyGoals: "goal", notifyAgainst: "against",
    notifyOvertime: "overtime", notifyFinal: "final"
  })

  Section {
    title: root.strings.t("notifications.title")
    about: root.strings.t(root.config.favorites.length ? "notifications.about" : "teams.noBell")
    Option { page: root; key: "notifications" }
    Stage {
      height: Style.space(112)
      Toast { anchors { right: parent.right; top: parent.top; margins: Style.space(12) } }
    }
    TextButton {
      anchors.right: parent.right
      text: root.strings.t("notifications.test")
      onClicked: root.words.sendSample(root.shown, root.config.teams)
    }
  }

  Section {
    visible: root.config.notifications
    title: root.strings.t("notifications.kinds")
    Steps {
      page: root; key: "notifySoon"; values: Settings.MINUTES_BEFORE
      labelOf: minutes => root.timeOrOff(minutes * 60)
      onPicked: root.shown = "soon"
    }
    Chips {
      page: root
      columns: 5
      icons: ({
        notifyStart: "\u{F0879}", notifyGoals: "\u{F078F}", notifyAgainst: "\u{F0ECD}",
        notifyOvertime: "\u{F051B}", notifyFinal: "\u{F023C}"
      })
      onToggled: key => root.shown = root.kinds[key]
    }
  }

  // As Omarchy puts them up.
  component Toast: Rectangle {
    id: toast
    readonly property var note: root.words.writeSample(root.shown, root.config.teams)
    width: Style.space(330); height: Style.space(68)
    radius: Style.cornerRadius
    color: Commons.Color.notifications.background
    border { color: Commons.Color.notifications.border; width: Math.max(1, Style.space(2)) }
    opacity: root.config.notifications ? 1 : 0.45
    Behavior on opacity { NumberAnimation { duration: Style.duration(180) } }
    Logo {
      id: logo
      x: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(66); height: Style.space(46)
      source: toast.note.image
    }
    Column {
      anchors { left: logo.right; leftMargin: Style.space(10); right: parent.right; rightMargin: Style.space(8) }
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(3)
      Label {
        width: parent.width; elide: Text.ElideRight
        text: toast.note.title
        color: Commons.Color.notifications.text
        font { pixelSize: Style.font.title; bold: true }
      }
      Label {
        width: parent.width; elide: Text.ElideRight
        text: toast.note.body
        color: Commons.Color.notifications.text
        muted: true
      }
    }
  }
}
