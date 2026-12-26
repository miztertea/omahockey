import QtQuick
import qs.Commons

// Omarchy's ease-out, for what comes in or moves. Off when animations are.
NumberAnimation {
  property int ms: 200
  duration: Style.duration(ms)
  easing.type: Easing.Bezier
  easing.bezierCurve: Style.easeOut
}
