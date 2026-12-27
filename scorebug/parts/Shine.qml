import QtQuick
import qs.Commons

// A sweep of light across something.
Item {
  id: shine

  required property real beam            // how wide the light is
  property real position: -0.3          // and where, in widths of the whole
  function sweep() { sweeping.restart() }
  function stop() { sweeping.stop() }

  clip: true

  Rectangle {
    x: shine.position * shine.width; y: -parent.height / 2
    width: shine.beam; height: parent.height * 2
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
