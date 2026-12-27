import QtQuick
import "../controls"

// Text on the bracket, sized along with it.
Label {
  required property real unit
  property real size: 12
  font.pixelSize: Math.max(8, Math.round(size * unit))
}
