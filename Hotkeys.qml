import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "lib/Hotkeys.js" as Hotkeys

// Puts the hotkeys picked in the settings into Hyprland while it runs, some of
// them in place of others. Nobody's config is touched: when Hyprland reads it
// again everything is as it was, and ours go back in.
Item {
  id: root

  required property var strings
  required property var hotkeys         // by action
  property var taken: ({})              // what else has a hotkey, by its keys
  signal pressed(string action)

  readonly property string wanted: JSON.stringify(hotkeys)
  onWantedChanged: refresh()
  Component.onCompleted: refresh()
  Component.onDestruction: if (wanted !== "{}") startOver()

  function startOver() { Quickshell.execDetached(["hyprctl", "reload", "config-only"]) }
  function refresh() { stale = true; look.running = true }
  property bool stale: false            // those in there may be from before

  Process {
    id: look
    command: ["hyprctl", "-j", "binds"]
    stdout: StdioCollector {
      onStreamFinished: {
        let binds = []
        try { binds = JSON.parse(text) } catch (e) { console.warn("omahockey: hotkeys:", e) }
        if (!binds.some(Hotkeys.isOurs)) root.put(Hotkeys.taken(binds))
        else if (root.stale) root.startOver()
        root.stale = false
      }
    }
  }
  function put(others) {
    taken = others
    const lua = Hotkeys.bindAll(hotkeys, others, action => strings.t("hotkey." + action))
    if (lua) Quickshell.execDetached(["hyprctl", "eval", lua])
  }
  Connections {
    target: Hyprland
    function onRawEvent(event) { if (event.name === "configreloaded") look.running = true }
  }

  // qmllint disable unresolved-type required
  Variants {
    model: Hotkeys.ACTIONS
    GlobalShortcut {
      required property string modelData
      appid: "omahockey"
      name: modelData
      description: root.strings.t("hotkey." + modelData)
      onPressed: root.pressed(modelData)
    }
  }
  // qmllint enable unresolved-type required
}
