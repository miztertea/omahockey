import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../controls"

// What to be told about and what that looks like, here and elsewhere.
SettingsPage {
  id: root
  name: "notifications"

  required property var words           // see Notifier
  required property var hooks           // see Webhooks.qml

  Section {
    title: root.strings.t("notifications.omarchy")
    about: root.config.favorites.length ? "" : root.strings.t("teams.noBell")
    Option { page: root; key: "notifications" }
    Column {
      visible: root.config.notifications
      width: parent.width
      spacing: Style.space(12)
      Heading { text: root.strings.t("notifications.preview") }
      EventPicker { id: event; page: root; onSent: root.words.sendSample(kind, root.config.teams) }
      Stage {
        height: Style.space(112)
        Toast { anchors { right: parent.right; top: parent.top; margins: Style.space(12) } }
      }
      Heading { text: root.strings.t("bar.look") }
      NoteBox { page: root }
      Heading { text: root.strings.t("notifications.events") }
      Notices { page: root }
    }
  }

  Section {
    title: root.strings.t("webhooks.title")
    corner: Label { text: hookBox.answer }
    HookBox { id: hookBox; page: root; words: root.words; hooks: root.hooks }
  }

  // As Omarchy puts them up.
  component Toast: Rectangle {
    id: toast
    readonly property var note: root.words.writeSample(event.kind, root.config.teams)
    width: Style.space(360); height: Style.space(68)
    radius: Style.cornerRadius
    color: Commons.Color.notifications.background
    border { color: Commons.Color.notifications.border; width: Math.max(1, Style.space(2)) }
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
