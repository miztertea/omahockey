import QtQuick
import qs.Commons
import qs.Ui
import "../../lib/Settings.js" as Settings

// The kind of notification to look at, and to send for a try.
Item {
  id: picker

  required property var page            // a SettingsPage, or see HookBox.qml
  property string kind: "goal"
  property bool ready: true
  signal sent()

  width: parent.width; height: kinds.height

  Label {
    text: picker.page.strings.t("notifications.event")
    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
  }
  Dropdown {
    id: kinds
    anchors { left: parent.left; leftMargin: picker.page.answersAt; right: send.left; rightMargin: Style.space(8) }
    options: Object.keys(Settings.NOTIFY).map(value =>
      ({ value, label: picker.page.strings.t("option." + Settings.NOTIFY[value]) }))
    value: picker.kind
    onChanged: kind => picker.kind = kind
  }
  TextButton {
    id: send
    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
    enabled: picker.ready
    opacity: enabled ? 1 : 0.45
    text: picker.page.strings.t("notifications.test")
    onClicked: picker.sent()
  }
}
