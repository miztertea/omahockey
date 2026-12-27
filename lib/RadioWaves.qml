import QtQuick
import QtQuick.Shapes
import qs.Commons

// Waves going out from both sides of what it's around, for a radio that's on.
Item {
  id: waves

  property bool on: false
  required property color color
  property int beat: 1500
  readonly property real reach: Math.min(width, height)

  opacity: on ? 1 : 0
  visible: opacity > 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(200) } }

  Repeater {
    model: 2
    delegate: Shape {
      id: wave
      required property int index
      readonly property real radius: waves.reach * (0.37 + 0.13 * index)
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      Arc { startAngle: -38 }
      Arc { startAngle: 142 }

      component Arc: ShapePath {
        id: arc
        property real startAngle: 0
        strokeColor: waves.color
        strokeWidth: Math.max(1.5, waves.reach * 0.065)
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc {
          centerX: waves.width / 2; centerY: waves.height / 2
          radiusX: wave.radius; radiusY: wave.radius
          startAngle: arc.startAngle; sweepAngle: 76
        }
      }

      // The inner one first. Without animations they just stay.
      SequentialAnimation {
        running: waves.on && Style.duration(1) > 0
        loops: Animation.Infinite
        onStopped: wave.opacity = 1
        PauseAnimation { duration: waves.beat * 0.2 * wave.index }
        OpacityAnimator { target: wave; from: 0.15; to: 1; duration: waves.beat * 0.25; easing.type: Easing.OutCubic }
        OpacityAnimator { target: wave; from: 1; to: 0.15; duration: waves.beat * 0.55; easing.type: Easing.InOutSine }
        PauseAnimation { duration: waves.beat * 0.2 * (1 - wave.index) }
      }
    }
  }
}
