import QtQuick
import qs.Commons
import qs.Commons as Commons

// A line of tiles to drop another into.
Rectangle {
  id: tray

  required property var line            // one for each tile
  property alias delegate: tiles.delegate
  property string empty: ""             // for when there are none
  property int gap: -1                  // where the one that's carried would go, or -1

  // The keyboard goes along with a tile that's moved, or stays where one was.
  property int kept: -1
  onLineChanged: Qt.callLater(() => {
    if (kept >= 0) tiles.itemAt(Math.min(kept, tiles.count - 1))?.forceActiveFocus()
    kept = -1
  })
  function nudge(from, way, put) {
    if (!line[from + way]) return
    kept = from + way
    put(way < 0 ? from - 1 : from + 2)
  }

  // The gap at a place in another item: in front of the first tile that's further
  // along, a little outside too, or -1.
  function gapAt(item, x, y) {
    const { x: left, y: down } = tray.mapFromItem(item, x, y), around = Style.space(14)
    if (left < -around || left > tray.width + around || down < -around || down > tray.height + around) return -1
    const top = Util.clamp(down, row.y, row.y + Math.max(row.height, 1) - 1)
    const there = line.findIndex((_, i) => {
      const tile = tiles.itemAt(i), place = tile.mapToItem(tray, 0, 0), below = row.spacing / 2
      return top < place.y - below || top < place.y + tile.height + below && left < place.x + tile.width / 2
    })
    return there < 0 ? line.length : there
  }

  height: Math.max(row.height, Style.space(32)) + Style.space(16)
  radius: Style.cornerRadius
  color: Util.alpha(Commons.Color.popups.text, 0.04)
  border.width: 1
  border.color: gap >= 0 ? Commons.Color.accent : Util.alpha(Commons.Color.popups.text, 0.2)

  Label { visible: !tray.line.length; anchors.centerIn: parent; text: tray.empty; muted: true }
  Flow {
    id: row
    x: Style.space(8); y: x
    width: parent.width - 2 * x
    spacing: Style.space(6)
    Repeater { id: tiles; model: tray.line }
  }
  Rectangle {
    readonly property bool isLast: tray.gap >= tiles.count
    readonly property Item beside: tray.gap >= 0 ? tiles.itemAt(isLast ? tiles.count - 1 : tray.gap) : null
    visible: beside !== null
    x: row.x + (beside ? beside.x + (isLast ? beside.width + row.spacing / 2 : -row.spacing / 2) : 0) - width / 2
    y: row.y + (beside?.y ?? 0)
    width: Style.space(3); height: beside?.height ?? 0; radius: width / 2
    color: Commons.Color.accent
  }
}
