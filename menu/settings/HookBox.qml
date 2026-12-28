import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib/Webhooks.js" as Webhooks
import "../controls"

// One webhook at a time: which, whether it's on, and where it goes.
Column {
  id: box

  required property SettingsPage page
  required property var hooks           // see Webhooks.qml
  required property string kind         // to try it with
  property string service: Webhooks.SERVICES[0]
  readonly property var strings: page.strings
  readonly property var saved: page.config.webhooks
  readonly property bool ready: Webhooks.isReady(saved, service)
  // How the last one went.
  readonly property string answer: {
    const code = hooks.answers[service]
    if (code === undefined) return ""
    const said = code < 0 ? "sending" : !code ? "none" : code < 300 ? "sent" : "refused"
    return strings.t("answer." + said).arg(code)
  }

  width: parent.width
  spacing: Style.space(12)
  Component.onCompleted: service = Webhooks.active(saved)[0] ?? service

  Item {
    width: parent.width; height: services.height
    Label { text: box.strings.t("webhooks.service"); anchors.verticalCenter: parent.verticalCenter }
    Dropdown {
      id: services
      x: box.page.answersAt
      width: parent.width - x - send.width - Style.space(8)
      options: Webhooks.SERVICES.map(value => ({ value, label: box.strings.t("service." + value)
        + (Webhooks.isOn(box.saved, value) ? "  \u{F012C}" : "") }))    // a check
      value: box.service
      onChanged: service => box.service = service
    }
    TextButton {
      id: send
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      enabled: box.ready
      opacity: enabled ? 1 : 0.45
      text: box.strings.t("notifications.test")
      onClicked: box.hooks.sendSample(box.service, box.kind)
    }
  }
  Repeater {
    // With the service in them, so that no field is taken over by another one's.
    model: Webhooks.FIELDS[box.service].map(field => box.service + "." + field)
    delegate: Item {
      id: row
      required property string modelData
      readonly property var parts: modelData.split(".")
      readonly property string service: parts[0]
      readonly property string field: parts[1]
      readonly property bool wrong: input.text.trim() !== "" && !Webhooks.clean(service, field, input.text)
      function save() {
        pause.stop()
        const value = Webhooks.clean(service, field, input.text)
        if (value !== (box.saved[service]?.[field] ?? "")) {
          box.page.changed(Webhooks.change(box.saved, service, { [field]: value }))
        }
      }
      width: box.width; height: input.height
      Label { text: box.strings.t("webhooks." + row.field); anchors.verticalCenter: parent.verticalCenter }
      TextField {
        id: input
        x: box.page.answersAt
        width: parent.width - x
        foreground: row.wrong ? Commons.Color.urgent : Commons.Color.popups.text
        password: row.field === "token"
        revealed: activeFocus
        placeholderText: Webhooks.EXAMPLES[row.service][row.field]
        Component.onCompleted: text = box.saved[row.service]?.[row.field] ?? ""
        onTextEdited: pause.restart()
        onEditingFinished: row.save()
      }
      // Pasted is enough, without leaving the field.
      Timer { id: pause; interval: 400; onTriggered: row.save() }
    }
  }
  Option {
    page: box.page; key: "webhook"
    enabled: box.ready
    opacity: enabled ? 1 : 0.45
    on: Webhooks.isOn(box.saved, box.service)
    onFlipped: on => page.changed(Webhooks.change(box.saved, box.service, { on }))
  }
}
