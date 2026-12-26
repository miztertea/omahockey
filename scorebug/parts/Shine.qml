import QtQuick
import qs.Commons

// A sweep of light across the whole strip.
Item {
  id: shine

  required property var bug
  readonly property Item strip: bug.stripItem
  property real position: -0.3          // of the light, in widths of the strip
  function sweep() { sweeping.restart() }
  function stop() { sweeping.stop() }

  x: strip.x; y: bug.shape ? bug.shape.bodyY : 0
  width: strip.width; height: bug.shape ? bug.shape.bodyH : 0
  clip: true

  Rectangle {
    x: shine.position * shine.width; y: -parent.height / 2
    width: shine.bug.px(110); height: parent.height * 2
    rotation: 18
    opacity: sweeping.running ? 0.55 : 0
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: "#00FFFFFF" }
      GradientStop { position: 0.5; color: "#FFFFFFFF" }
      GradientStop { position: 1; color: "#00FFFFFF" }
    }
  }
  NumberAnimation {
    id: sweeping
    target: shine; property: "position"; from: -0.3; to: 1.2
    duration: Style.duration(900); easing.type: Easing.OutCubic
  }
}
