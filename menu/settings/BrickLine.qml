import QtQuick
import qs.Commons

// The bar's line, or one it could be.
Row {
  id: line

  required property var pieces
  required property var feed

  spacing: Style.space(7)
  Repeater {
    model: line.pieces.length
    delegate: Brick {
      required property int index
      piece: line.pieces[index] ?? {}
      feed: line.feed
    }
  }
}
