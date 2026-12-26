import QtQuick
import qs.Commons

// The scorebug's lettering. bug, here and in everything else in this folder,
// is the ScoreBug it belongs to.
Text {
  required property var bug
  property real size: 40
  property bool bold: true
  // Shrinks to fit this rather than run past it.
  property real maxWidth: Infinity
  readonly property real fitted: Math.min(1, maxWidth / Math.max(1, implicitWidth))

  textFormat: Text.PlainText
  font.family: Style.font.family
  font.pixelSize: Math.max(1, Math.round(size * bug.unit * bug.lettering))
  font.weight: bold ? Font.DemiBold : Font.Normal
  font.features: { "tnum": 1 }          // digits of one width, for the clock
  renderType: Text.QtRendering
  scale: fitted
}
