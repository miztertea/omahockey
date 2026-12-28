import QtQuick
import qs.Commons
import "../../lib"
import "../controls"

// A piece of the bar's line, as BarLine.js tells it.
Item {
  id: brick

  required property var piece
  required property var feed
  property color color: words.color

  implicitWidth: piece.logo ? Style.space(26) : words.implicitWidth
  implicitHeight: Style.space(20)

  Label {
    id: words
    anchors.centerIn: parent
    text: brick.piece.icon ?? brick.piece.text ?? ""
    font.pixelSize: brick.piece.icon ? Style.space(17) : Style.font.body
  }
  TeamBadge {
    // They have a margin of their own.
    anchors { fill: parent; margins: -Style.space(2) }
    visible: !!brick.piece.logo
    abbrev: brick.piece.logo ?? ""
    kitFor: brick.feed.kit
    beside: words.color
  }
}
