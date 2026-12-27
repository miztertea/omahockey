import QtQuick
import QtQuick.Controls
import "../../lib"

// Rows of one height in a DropPanel, ten at most: the rest scroll.
ListView {
  id: list

  required property var bug
  required property real rowH
  property real room: Infinity
  // What's left of a row beside the scroll mark.
  readonly property real rowW: width - (count > rows ? bug.px(12) : 0)
  // One at least, to say there's nothing.
  readonly property int rows: Math.max(1, Math.min(count, 10,
    Math.max(2, Math.floor((room + spacing) / (rowH + spacing)))))

  height: rows * (rowH + spacing) - spacing
  clip: true
  boundsBehavior: Flickable.StopAtBounds
  ScrollBar.vertical: ScrollMark { width: Math.max(2, list.bug.px(4)); color: "#6A6A6A" }
}
