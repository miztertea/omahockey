import QtQuick
import qs.Commons

// Fills the top of a card, to drag it about by. Its home holds on to it a
// little, and elsewhere it stays where it's let go.
Item {
  id: mover

  required property Item card
  property real margin: 0               // how far around it can be taken hold of, too
  property point home
  property var saved: null              // as shares of the area, or null for at home
  property real areaW: 1
  property real areaH: 1
  signal placed(var at)                 // to save

  property bool moving: false
  property point start
  property point held                   // where the drag has it
  readonly property bool docked: moving
    ? Math.abs(held.x - home.x) < 48 && Math.abs(held.y - home.y) < 48 : !saved
  readonly property point spot: docked ? home : moving ? held : Qt.point(saved.x * areaW, saved.y * areaH)
  readonly property bool hovered: mouse.containsMouse || moving

  // Kept on the screen, given the room to leave on each side.
  function xIn(left, right) { return Math.round(Util.clamp(spot.x, left, Math.max(left, areaW - card.width - right))) }
  function yIn(top, bottom) { return Math.round(Util.clamp(spot.y, top, Math.max(top, areaH - card.height - bottom))) }

  DragHandler {
    id: drag
    margin: mover.margin
    target: null
    grabPermissions: PointerHandler.CanTakeOverFromAnything
    onActiveChanged: {
      if (active) mover.start = mover.held = Qt.point(mover.card.x, mover.card.y)
      else mover.placed(mover.docked ? null : { x: mover.card.x / mover.areaW, y: mover.card.y / mover.areaH })
      mover.moving = active
    }
    onActiveTranslationChanged: if (active) mover.held = Qt.point(mover.start.x + activeTranslation.x,
      mover.start.y + activeTranslation.y)
  }
  MouseArea {
    id: mouse
    anchors { fill: parent; margins: -mover.margin }
    hoverEnabled: true
    cursorShape: mover.moving ? Qt.ClosedHandCursor : Qt.OpenHandCursor
  }
}
