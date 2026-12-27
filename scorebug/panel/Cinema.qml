import QtQuick
import Quickshell
import Quickshell.Wayland

// The whole screen, for a video. Escape or F leaves it, space pauses, M mutes,
// and the arrows skip five seconds or change the volume.
PanelWindow {
  id: cinema

  required property var deck            // see Player.qml
  readonly property var bug: deck.bug

  color: "#000000"
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "omahockey-video"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  function louder(by) {
    bug.volume = Math.max(0, Math.min(1, bug.volume + by))
    bug.muted = false
  }

  Item {
    focus: true
    Keys.onPressed: event => {
      const { deck, bug } = cinema
      const leave = () => { deck.full = false }
      const does = {
        [Qt.Key_Escape]: leave, [Qt.Key_F]: leave,
        [Qt.Key_Space]: () => deck.toggle(), [Qt.Key_M]: () => { bug.muted = !bug.muted },
        [Qt.Key_Left]: () => deck.seek(deck.position - 5000), [Qt.Key_Right]: () => deck.seek(deck.position + 5000),
        [Qt.Key_Up]: () => cinema.louder(0.1), [Qt.Key_Down]: () => cinema.louder(-0.1)
      }[event.key]
      if (!does) return
      does()
      event.accepted = true
    }
  }
}
