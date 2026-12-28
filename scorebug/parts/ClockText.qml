import QtQuick

// The clock, or what stands in for it: FINAL, or a time of day. As wide as
// "00:00" at least, so nothing twitches as the digits change, and placed by
// the ink of the digits: the line box leaves room for descenders, which would
// sit the time high.
Item {
  id: clock

  required property var bug
  property real size: 27
  property color color: bug.ink
  property real maxWidth: Infinity

  readonly property real natural: Math.max(label.implicitWidth, metrics.width)
  readonly property real fitted: Math.min(1, maxWidth / Math.max(1, natural))
  readonly property rect digits: metrics.tightBoundingRect

  visible: bug.clockLabel !== ""
  opacity: bug.old ? 0.4 : 1
  width: natural * fitted
  height: Math.ceil(digits.height)

  TextMetrics { id: metrics; font: label.font; text: "00:00" }
  BugText {
    id: label
    bug: clock.bug
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(parent.height / 2 - baselineOffset - (clock.digits.y + clock.digits.height / 2))
    text: clock.bug.clockLabel
    color: clock.color
    size: clock.size
    scale: clock.fitted
  }
}
