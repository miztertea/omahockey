import QtQuick
import qs.Commons

// The scorebug's lettering. bug is the ScoreBug it belongs to, here and in
// everything else in this folder.
Text {
  required property var bug
  property real size: 40
  property bool bold: true
  // Shrinks to this width rather than run past it; 0 for no limit.
  property real most: 0
  textFormat: Text.PlainText
  font.family: Style.font.family
  font.pixelSize: Math.max(1, Math.round(size * bug.fu))
  font.weight: bold ? Font.DemiBold : Font.Normal
  font.features: { "tnum": 1 }
  renderType: Text.QtRendering
  scale: most > 0 ? Math.min(1, most / Math.max(1, implicitWidth)) : 1
}
