import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib"
import "../../lib/Settings.js" as Settings
import "../controls"

// What to be told about, and what that looks like.
SettingsPage {
  id: root
  name: "notifications"
  // Whether there are any at all stays.
  fresh: standard(Object.values(Settings.NOTIFY).concat("noteIcon", Object.keys(Settings.NOTE_LINES)))

  required property var words           // see Notifier
  property string shown: "goal"         // the kind to try

  Section {
    title: root.strings.t("notifications.preview")
    Item {
      width: parent.width; height: events.height
      Label { text: root.strings.t("notifications.event"); anchors.verticalCenter: parent.verticalCenter }
      Dropdown {
        id: events
        x: root.answersAt
        width: parent.width - x - send.width - Style.space(8)
        options: root.words.kinds.map(value =>
          ({ value, label: root.strings.t("option." + Settings.NOTIFY[value]) }))
        value: root.shown
        onChanged: kind => root.shown = kind
      }
      TextButton {
        id: send
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: root.strings.t("notifications.test")
        onClicked: root.words.sendSample(root.shown, root.config.teams)
      }
    }
    Stage {
      height: Style.space(112)
      Toast { anchors { right: parent.right; top: parent.top; margins: Style.space(12) } }
    }
  }

  Section {
    title: root.strings.t("bar.look")
    NoteBox { page: root }
  }

  Section {
    title: root.strings.t("notifications.omarchy")
    about: root.config.favorites.length ? "" : root.strings.t("teams.noBell")
    Option { page: root; key: "notifications" }
    Steps {
      visible: root.config.notifications
      page: root; key: "notifySoon"; values: Settings.MINUTES_BEFORE
      labelOf: minutes => root.timeOrOff(minutes * 60)
    }
    Chips {
      visible: root.config.notifications
      page: root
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

  // Only a place for it so far.
  Section {
    enabled: false
    opacity: 0.45
    title: root.strings.t("notifications.webhook")
    corner: Label { text: root.strings.t("notifications.later") }
    Item {
      width: parent.width; height: address.height
      Label { text: root.strings.t("notifications.address"); anchors.verticalCenter: parent.verticalCenter }
      TextField {
        id: address
        x: root.answersAt
        width: parent.width - x
        foreground: Commons.Color.popups.text
        placeholderText: "http://homeassistant.local:8123/api/webhook/…"
      }
    }
  }

  // As Omarchy puts them up.
  component Toast: Rectangle {
    id: toast
    readonly property var note: root.words.writeSample(root.shown, root.config.teams)
    width: Style.space(360); height: Style.space(68)
    radius: Style.cornerRadius
    color: Commons.Color.notifications.background
    border { color: Commons.Color.notifications.border; width: Math.max(1, Style.space(2)) }
    opacity: root.config.notifications ? 1 : 0.45
    Behavior on opacity { NumberAnimation { duration: Style.duration(180) } }
    Item {
      id: picture
      visible: root.config.noteIcon !== "none"
      x: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(66); height: Style.space(46)
      Logo { anchors.fill: parent; source: toast.note.image }
      Label {
        anchors.centerIn: parent
        text: toast.note.icon
        color: Commons.Color.notifications.text
        font.pixelSize: Style.space(34)
      }
    }
    Column {
      anchors { left: picture.visible ? picture.right : parent.left; leftMargin: Style.space(10) }
      anchors { right: parent.right; rightMargin: Style.space(8) }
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
        visible: text !== ""
        text: toast.note.body
        color: Commons.Color.notifications.text
        muted: true
      }
    }
  }
}
