import QtQuick
import qs.Commons
import "../../lib/Roam.js" as Roam

// A tile that can be carried off. It only says so: where it goes is up to
// whoever has it. A click that didn't move is a tap. Shift with an arrow is for a
// place further along its line.
Tile {
  id: tile

  property point start
  property bool carried: false
  signal tapped()
  signal carry(real x, real y)          // to here, from its own corner
  signal dropped()
  signal canceled()
  signal nudged(int way)
  Keys.onPressed: event => {
    const way = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1 }[Roam.arrow(event)]
    event.accepted = !!way && !!(event.modifiers & Qt.ShiftModifier)
    if (event.accepted) nudged(way)
  }

  // Put off, so the release's own click still sees it. A key's click never should.
  function settle() { carried = false }

  implicitHeight: Style.space(32)
  area.preventStealing: true
  onClicked: if (!carried) tapped()
  Connections {
    target: tile.area
    function onPressed(event) { tile.start = Qt.point(event.x, event.y) }
    function onPositionChanged(event) {
      if (!tile.area.pressed) return
      const far = Math.hypot(event.x - tile.start.x, event.y - tile.start.y) > Style.space(6)
      if (!tile.carried && !far) return
      tile.carried = true
      tile.carry(event.x, event.y)
    }
    function onReleased() {
      // First: dropping can rebuild the line, and this tile with it.
      Qt.callLater(tile.settle)
      if (tile.carried) tile.dropped()
    }
    function onCanceled() {
      tile.canceled()
      tile.settle()
    }
  }
}
