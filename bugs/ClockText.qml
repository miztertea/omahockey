import QtQuick

// The clock, or what stands in for it: FINAL, or a time of day. As wide as
// "00:00" at least, so nothing twitches as the digits change, and placed by
// the ink of the digits: the line box leaves room for descenders, which would
// sit the time high.
Item {
  id: clock
  required property var bug
  property real size: 27
  property real most: 0
  property color ink: bug.ink
  readonly property real natural: Math.max(label.implicitWidth, metrics.width)
  readonly property real fit: most > 0 ? Math.min(1, most / Math.max(1, natural)) : 1
  visible: bug.clockLabel !== ""
  width: natural * fit
  height: Math.ceil(metrics.tightBoundingRect.height)
  TextMetrics { id: metrics; font: label.font; text: "00:00" }
  BugText {
    id: label
    bug: clock.bug
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(parent.height / 2 - baselineOffset - (metrics.tightBoundingRect.y + metrics.tightBoundingRect.height / 2))
    text: clock.bug.clockLabel; color: clock.ink; size: clock.size
    scale: clock.fit
  }
}
