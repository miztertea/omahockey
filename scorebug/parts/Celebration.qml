import QtQuick
import qs.Commons
import "../../lib"

// The timing of a banner over one side of the scorebug: it slides in, pulses,
// stays a moment and slides out. Banner.qml draws it.
SequentialAnimation {
  id: celebration

  property string side: ""
  property real reveal: 0
  property real pulse: 1

  property int enter: 240
  property int beats: 2
  property int beat: 260            // half of one, up or down
  property real swell: 1.12
  property int beatEasing: Easing.OutCubic
  property int hold: 500
  property int leave: 160
  // With animations off it doesn't move, but it's up as long.
  readonly property int moving: enter + 2 * beats * beat

  EaseOut { target: celebration; property: "reveal"; from: 0; to: 1; ms: celebration.enter }
  SequentialAnimation {
    loops: celebration.beats
    Beat { from: 1; to: celebration.swell }
    Beat { from: celebration.swell; to: 1 }
  }
  PauseAnimation { duration: celebration.hold + celebration.moving - Style.duration(celebration.moving) }
  NumberAnimation {
    target: celebration; property: "reveal"; from: 1; to: 0
    duration: Style.duration(celebration.leave); easing.type: Easing.OutCubic
  }

  component Beat: NumberAnimation {
    target: celebration
    property: "pulse"
    duration: Style.duration(celebration.beat)
    easing.type: celebration.beatEasing
  }
}
