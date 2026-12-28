import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "../../lib/Hotkeys.js" as Hotkeys
import "../../lib/Settings.js" as Settings
import "../controls"

// The keybindings: click one, and press the keys. If something else has them
// already, it asks first.
Column {
  id: root

  required property SettingsPage page
  readonly property var strings: page.strings
  readonly property var config: page.config
  property var taken: ({})              // what else has a hotkey, by its keys
  property string recording: ""         // the action whose keys are awaited
  property bool unusable: false         // the ones just pressed
  property var asking: null             // { action, keys }, to replace what has them

  // What takes the keys while some are awaited.
  readonly property Item catcher: recording || asking ? keyboard : null

  readonly property var icons: ({
    scorebug: Settings.PAGE_ICONS.scorebug, panel: "\u{F0B77}", pin: "\u{F0403}", radio: "\u{F02CB}",
    games: "\u{F0279}", menu: "\u{F035C}"
  })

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
    page.changed({ hotkeys })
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
  Timer { id: waiting; interval: 15000; onTriggered: { root.recording = ""; root.asking = null } }

  width: parent.width
  spacing: Style.space(6)

  FocusScope {
    id: keyboard
    onActiveFocusChanged: if (!activeFocus) root.recording = ""
    Keys.onPressed: event => {
      const { key, modifiers, nativeScanCode } = event
      event.accepted = root.recording !== "" || root.asking !== null
      // Still held down from picking it.
      if (event.isAutoRepeat) return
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

  component Hotkey: Item {
    id: hotkey
    required property string modelData
    readonly property bool on: root.recording === modelData
    readonly property bool asks: root.asking?.action === modelData
    readonly property string keys: (asks ? root.asking.keys : root.config.hotkeys[modelData]) ?? ""
    readonly property string holder: keys ? root.holder(keys, modelData) : ""
    width: parent.width; height: Style.space(38)

    Label {
      id: icon
      width: Style.space(28)
      anchors.verticalCenter: parent.verticalCenter
      text: root.icons[hotkey.modelData]
      font.pixelSize: Style.font.iconLarge
      color: hotkey.keys ? Commons.Color.accent : Commons.Color.popups.text
      muted: !hotkey.keys
    }
    Label {
      id: name
      anchors { left: icon.right; verticalCenter: parent.verticalCenter }
      text: root.strings.t("hotkey." + hotkey.modelData)
    }
    Label {
      anchors { left: name.right; leftMargin: Style.space(16); right: answers.left; rightMargin: Style.space(12) }
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignRight
      elide: Text.ElideRight
      text: hotkey.on ? root.strings.t(root.unusable ? "hotkeys.unusable" : "hotkeys.how")
        : hotkey.holder ? root.strings.t(hotkey.asks ? "hotkeys.ask" : "hotkeys.instead").arg(hotkey.holder) : ""
      color: hotkey.asks || root.unusable ? Commons.Color.warning : Commons.Color.popups.text
      font.pixelSize: Style.font.bodySmall
      muted: true
    }
    Row {
      id: answers
      anchors { right: box.left; rightMargin: visible ? Style.space(8) : 0; verticalCenter: parent.verticalCenter }
      width: visible ? implicitWidth : 0
      visible: hotkey.asks
      spacing: Style.space(8)
      TextButton { text: root.strings.t("hotkeys.cancel"); onClicked: root.asking = null }
      TextButton { text: root.strings.t("hotkeys.replace"); onClicked: root.save(hotkey.modelData, hotkey.keys) }
    }
    Tile {
      id: box
      anchors.right: parent.right
      width: Style.space(200); height: parent.height
      on: hotkey.on || hotkey.asks
      onClicked: root.record(hotkey.modelData)
      Label {
        id: words
        visible: hotkey.on || !hotkey.keys
        anchors.centerIn: parent
        text: root.strings.t(hotkey.on ? "hotkeys.press" : "hotkeys.none")
        muted: !hotkey.on
      }
      Keycaps { visible: !words.visible; anchors.centerIn: parent; keys: hotkey.keys || "SUPER" }
    }
  }
}
