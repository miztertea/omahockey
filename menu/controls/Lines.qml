import QtQuick
import qs.Commons

// Two lines, the first one louder.
Column {
  id: lines

  property string over: ""
  property string under: ""
  property int side: Text.AlignLeft

  spacing: Style.space(1)
  Label {
    width: parent.width; elide: Text.ElideRight; horizontalAlignment: lines.side
    text: lines.over
    font.bold: true
  }
  Label {
    visible: text !== ""
    width: parent.width; elide: Text.ElideRight; horizontalAlignment: lines.side
    text: lines.under
    font.pixelSize: Style.font.bodySmall
    muted: true
  }
}
