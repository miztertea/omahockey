import QtQuick
import Quickshell
import Quickshell.Wayland

// A window over the desktop, that never takes the keyboard.
PanelWindow {
  id: overlay

  required property var config
  property bool shown: false

  // Unplugging a screen closes the windows on it, and they stay closed until
  // they're shown anew. Once for each change of screens, in case it closes for
  // another reason.
  property bool reopening: false
  property bool tried: false
  function reopen() {
    if (!shown || reopening || tried) return
    tried = reopening = true
    Qt.callLater(() => overlay.reopening = false)
  }
  onClosed: reopen()
  Connections {
    target: Quickshell
    function onScreensChanged() {
      overlay.tried = false
      if (!overlay.visible) overlay.reopen()
    }
  }

  visible: shown && !reopening
  color: "transparent"
  exclusionMode: ExclusionMode.Normal
  // Fullscreen apps cover the top layer, and the overlay covers them.
  WlrLayershell.layer: config.fullscreen === "over" ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.namespace: "omahockey"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
}
