import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib"
import "../../lib/Settings.js" as Settings
import "../../lib/Webhooks.js" as Webhooks
import "../controls"

// The webhooks, side by side, and all about the one that's picked: where it goes,
// what it's told and how that reads.
Column {
  id: box

  required property SettingsPage page
  required property var words           // see Notifier.qml
  required property var hooks           // see Webhooks.qml
  property string picked: ""
  readonly property var strings: page.strings
  readonly property var all: page.config.webhooks
  readonly property var hook: all.find(({ id }) => id === picked) ?? all[0] ?? null
  // By themselves, so that a change to the rest leaves the fields alone.
  readonly property string hookId: hook?.id ?? ""
  readonly property string service: hook?.service ?? ""
  readonly property bool ready: hook !== null && Webhooks.isReady(hook)
  // How the last one went.
  readonly property string answer: {
    const code = hooks.answers[hookId]
    if (code === undefined) return ""
    const said = code < 0 ? "sending" : !code ? "none" : code < 300 ? "sent" : "refused"
    return strings.t("answer." + said).arg(code)
  }

  function create() {
    const id = Date.now().toString(36)
    page.changed(Settings.addHook(page.config, id))
    picked = id
  }
  // "Discord", and "Discord 2" for another.
  function nameOf(hook) {
    const at = all.filter(({ service }) => service === hook.service).findIndex(({ id }) => id === hook.id)
    return strings.t("service." + hook.service) + (at > 0 ? " " + Commons.I18n.formatNumber(at + 1) : "")
  }

  // What the controls need of a page, for the settings of this one.
  QtObject {
    id: scope
    readonly property var strings: box.strings
    readonly property var config: box.hook ?? defaults
    readonly property var defaults: Settings.readHook({ service: "discord" }, 0)
    readonly property real answersAt: box.page.answersAt
    readonly property Flickable scroller: box.page.scroller
    function timeOrOff(seconds) { return box.page.timeOrOff(seconds) }
    signal changed(var values)
    onChanged: values => box.page.changed(Settings.changeHook(box.page.config, box.hookId, values))
  }

  width: parent.width
  spacing: Style.space(12)

  Flow {
    width: parent.width
    spacing: Style.space(8)
    Repeater {
      model: box.all
      delegate: Tile {
        required property var modelData
        width: name.implicitWidth + Style.space(28); height: Style.space(36)
        on: modelData.id === box.hookId
        onClicked: box.picked = modelData.id
        Label {
          id: name
          anchors.centerIn: parent
          text: box.nameOf(parent.modelData) + (parent.modelData.on && Webhooks.isReady(parent.modelData)
            ? "  \u{F012C}" : "")         // a check
        }
      }
    }
    Tile {
      visible: box.all.length < Settings.MAX_HOOKS
      width: plus.implicitWidth + Style.space(28); height: Style.space(36)
      onClicked: box.create()
      Label { id: plus; anchors.centerIn: parent; text: "\u{F0415}  " + box.strings.t("webhooks.add") }
    }
  }

  Column {
    visible: box.hook !== null
    width: parent.width
    spacing: Style.space(12)

    Item {
      width: parent.width; height: services.height
      Label { text: box.strings.t("webhooks.service"); anchors.verticalCenter: parent.verticalCenter }
      Dropdown {
        id: services
        x: box.page.answersAt
        width: parent.width - x
        options: Webhooks.SERVICES.map(value => ({ value, label: box.strings.t("service." + value) }))
        value: box.service
        // Another one's address is no good to it. Picking undoes the binding.
        onChanged: service => {
          scope.changed({ service, on: false })
          value = Qt.binding(() => box.service)
        }
      }
    }
    Repeater {
      // With whose they are, so that no field is taken over by another's.
      model: (Webhooks.FIELDS[box.service] ?? []).map(field => [box.hookId, box.service, field].join("."))
      delegate: Item {
        id: row
        required property string modelData
        readonly property var parts: modelData.split(".")
        readonly property string service: parts[1]
        readonly property string field: parts[2]
        readonly property bool wrong: input.text.trim() !== "" && !Webhooks.clean(service, field, input.text)
        readonly property var mine: box.all.find(({ id }) => id === parts[0])
        readonly property string saved: mine?.[field] ?? ""
        property bool edited: false
        onSavedChanged: if (!edited) input.text = saved
        function save() {
          pause.stop()
          if (!edited) return
          edited = wrong
          const value = Webhooks.clean(service, field, input.text)
          if (mine?.service !== service || value === mine[field]) return
          box.page.changed(Settings.changeHook(box.page.config, mine.id, { [field]: value }))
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
          Component.onCompleted: text = row.saved
          onTextEdited: { row.edited = true; pause.restart() }
          onEditingFinished: row.save()
        }
        // Pasted is enough, without leaving the field. Not what's still being typed.
        Timer { id: pause; interval: 400; onTriggered: if (!row.wrong && input.text) row.save() }
        Component.onDestruction: if (!wrong) save()
      }
    }
    Option {
      page: scope; key: "on"
      enabled: box.ready
      opacity: enabled ? 1 : 0.45
    }

    Heading { text: box.strings.t("notifications.preview") }
    EventPicker {
      id: event
      page: scope
      ready: box.ready
      onSent: box.hooks.sendSample(box.hook, kind)
    }
    Column {
      visible: !Webhooks.WHOLE.includes(box.service)
      width: parent.width
      spacing: Style.space(12)
      // Near enough to what comes out at the other end.
      Card {
        id: sample
        readonly property var made: box.words.sample(event.kind, box.page.config.teams)
        readonly property var note: box.words.write(...made, scope.config)
        width: parent.width; height: lines.height + Style.space(24)
        Rectangle {
          width: Style.space(4); height: parent.height
          color: box.page.feed.kit(sample.note.team).primary
        }
        Column {
          id: lines
          x: Style.space(18); y: Style.space(12)
          width: parent.width - 2 * x
          spacing: Style.space(4)
          Label { width: parent.width; elide: Text.ElideRight; text: sample.note.title; font.bold: true }
          Label {
            width: parent.width; elide: Text.ElideRight
            visible: text !== ""
            text: sample.note.body
            muted: true
          }
        }
      }
      Heading { text: box.strings.t("bar.look") }
      NoteBox { page: scope; pictured: false }
    }

    Heading { text: box.strings.t("notifications.events") }
    Notices { page: scope }

    HoldButton {
      anchors.right: parent.right
      width: Style.space(200)
      text: box.strings.t("webhooks.remove")
      hint: box.strings.t("webhooks.hold")
      hold: 1500
      onHeld: { box.page.changed(Settings.removeHook(box.page.config, box.hookId)); box.forceActiveFocus() }
    }
  }
}
