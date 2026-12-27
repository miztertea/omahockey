import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import "../../lib/Hotkeys.js" as Hotkeys
import "../controls"

// A hotkey for each thing to do: click one, and press the keys. If something
// else has them already, it asks first.
SettingsPage {
  id: root

  property var taken: ({})              // what else has a hotkey, by its keys
  property string recording: ""         // the action whose keys are awaited
  property bool unusable: false         // the ones just pressed
  property var asking: null             // { action, keys }, to replace what has them

  function record(action) {
    unusable = false
    asking = null
    recording = recording === action ? "" : action
    if (recording) { keyboard.forceActiveFocus(); waiting.restart() }
  }
  function press(keys) {
    const action = recording
    waiting.restart()
    unusable = !keys
    if (!keys) return
    recording = ""
    if (holder(keys, action)) asking = { action, keys }
    else save(action, keys)
  }
  // Off without keys. Another of ours that had them goes without.
  function save(action, keys) {
    recording = ""
    asking = null
    const hotkeys = {}
    for (const other in config.hotkeys) {
      if (other !== action && config.hotkeys[other] !== keys) hotkeys[other] = config.hotkeys[other]
    }
    if (keys) hotkeys[action] = keys
    changed({ hotkeys })
  }
  // What has these keys already, or "".
  function holder(keys, action) {
    const ours = Hotkeys.ACTIONS.find(other => other !== action && config.hotkeys[other] === keys)
    if (ours) return strings.t("hotkey." + ours)
    return keys in taken ? taken[keys] || strings.t("hotkeys.something") : ""
  }

  // Hyprland's own hotkeys wait, or it would act on them before they got here.
  // Not for ever, if somebody walks away.
  ShortcutInhibitor { window: root.QsWindow.window; enabled: root.recording !== "" }
  Timer { id: waiting; interval: 15000; onTriggered: root.recording = "" }

  Section {
    title: root.strings.t("hotkeys.title")
    about: root.strings.t("hotkeys.about")

    FocusScope {
      id: keyboard
      onActiveFocusChanged: if (!activeFocus) root.recording = ""
      Keys.onPressed: event => {
        const { key, modifiers, nativeScanCode } = event
        event.accepted = root.recording !== "" || root.asking !== null
        if (root.asking) {
          if (key === Qt.Key_Escape) root.asking = null
          else if (key === Qt.Key_Return) root.save(root.asking.action, root.asking.keys)
        } else if (root.recording && !Hotkeys.isModifier(key)) {
          if (key === Qt.Key_Escape) root.recording = ""
          else if (key === Qt.Key_Backspace) root.save(root.recording, "")
          else root.press(Hotkeys.pressed(key, modifiers, nativeScanCode))
        }
      }
    }
    Repeater {
      model: Hotkeys.ACTIONS
      delegate: Hotkey {}
    }
  }

  component Hotkey: Column {
    id: hotkey
    required property string modelData
    readonly property bool on: root.recording === modelData
    readonly property bool asks: root.asking?.action === modelData
    readonly property string keys: (asks ? root.asking.keys : root.config.hotkeys[modelData]) ?? ""
    readonly property string holder: keys ? root.holder(keys, modelData) : ""
    width: parent.width
    spacing: Style.space(4)

    Item {
      width: parent.width; height: Style.space(32)
      Label { text: root.strings.t("hotkey." + hotkey.modelData); anchors.verticalCenter: parent.verticalCenter }
      Tile {
        anchors.right: parent.right
        width: words.width + Style.space(24); height: parent.height
        on: hotkey.on || hotkey.asks
        onClicked: root.record(hotkey.modelData)
        Label {
          id: words
          anchors.centerIn: parent
          text: hotkey.on ? root.strings.t("hotkeys.press")
            : hotkey.keys ? Hotkeys.label(hotkey.keys) : root.strings.t("off")
          muted: !hotkey.on && !hotkey.keys
        }
      }
    }
    About {
      visible: text !== ""
      text: hotkey.on ? root.strings.t(root.unusable ? "hotkeys.unusable" : "hotkeys.how")
        : hotkey.asks ? root.strings.t("hotkeys.ask").arg(Hotkeys.label(hotkey.keys)).arg(hotkey.holder)
        : hotkey.holder ? root.strings.t("hotkeys.instead").arg(hotkey.holder) : ""
    }
    Row {
      visible: hotkey.asks
      anchors.right: parent.right
      spacing: Style.space(8)
      TextButton { text: root.strings.t("hotkeys.cancel"); onClicked: root.asking = null }
      TextButton {
        text: root.strings.t("hotkeys.replace")
        onClicked: root.save(hotkey.modelData, hotkey.keys)
      }
    }
  }
}
