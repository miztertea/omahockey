import Quickshell
import Quickshell.Wayland

// A window over the desktop, that never takes the keyboard.
PanelWindow {
  required property var config

  color: "transparent"
  exclusionMode: ExclusionMode.Normal
  // Fullscreen apps cover the top layer, and the overlay covers them.
  WlrLayershell.layer: config.fullscreen === "over" ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.namespace: "omahockey"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
}
