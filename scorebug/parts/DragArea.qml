import QtQuick

// Drags something around: moved gives how far since the start, against frame,
// which stays put meanwhile. A press that goes nowhere is a tap.
MouseArea {
  id: area

  required property Item frame
  signal started()
  signal moved(real dx, real dy)
  signal ended()
  signal tapped()

  property point from
  property bool dragged: false

  preventStealing: true
  cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
  onPressed: mouse => { dragged = false; from = mapToItem(frame, mouse.x, mouse.y) }
  onPositionChanged: mouse => {
    if (!pressed) return
    const at = mapToItem(frame, mouse.x, mouse.y), dx = at.x - from.x, dy = at.y - from.y
    if (!dragged) {
      if (Math.abs(dx) + Math.abs(dy) < 6) return
      dragged = true
      started()
    }
    moved(dx, dy)
  }
  onReleased: if (dragged) ended(); else tapped()
  onCanceled: if (dragged) ended()
}
