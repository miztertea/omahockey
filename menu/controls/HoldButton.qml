import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"

// For what can't be undone: it has to be held, while a bar crosses it and gets
// brighter. Let go, or slip off, and nothing happens.
Card {
  id: button

  property string text: ""
  property string hint: ""              // while it's held
  property int hold: 3000
  property real progress: 0
  readonly property bool holding: filling.running
  signal held()

  function press() { if (enabled) filling.restart() }
  function release() { if (holding) { filling.stop(); emptying.restart() } }
  onEnabledChanged: release()

  implicitHeight: Style.space(36)
  clip: true
  opacity: enabled ? 1 : 0.4
  border.color: holding ? Commons.Color.accent
    : Util.alpha(Commons.Color.popups.text, mouse.containsMouse ? 0.3 : 0.1)
  activeFocusOnTab: true
  Keys.onPressed: event => {
    if (![Qt.Key_Space, Qt.Key_Return].includes(event.key)) return
    event.accepted = true
    if (!event.isAutoRepeat) press()
  }
  Keys.onReleased: event => { if (!event.isAutoRepeat) release() }
  onActiveFocusChanged: if (!mouse.pressed) release()

  // It takes as long with animations off.
  NumberAnimation {
    id: filling
    target: button; property: "progress"; from: 0; to: 1; duration: button.hold
    onFinished: {
      // There may be nothing left to hold, and the keys have to go somewhere.
      if (button.activeFocus) button.parent.forceActiveFocus()
      button.held()
      emptying.restart()
    }
  }
  EaseOut { id: emptying; target: button; property: "progress"; to: 0 }

  Rectangle {
    width: parent.width * button.progress; height: parent.height
    radius: button.radius
    color: Util.alpha(Commons.Color.accent, 0.2 + 0.7 * button.progress)
  }
  Label {
    anchors.centerIn: parent
    text: button.holding ? button.hint : button.text
  }
  FocusRing {}
  ClickArea {
    id: mouse
    onPressed: button.press()
    onReleased: button.release()
    onCanceled: button.release()
    onContainsMouseChanged: if (!containsMouse) button.release()
  }
}
