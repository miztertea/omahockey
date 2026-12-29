import QtQuick
import qs.Commons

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

  // A correction fades in, so it isn't taken for a tick: the clock going back up, or on by more
  // than a late tick. Not as the scorebug comes up, nor from one game or period to the next.
  readonly property string shownFor: bug.up && bug.live
    ? [bug.game.id, bug.game.period, bug.intermission].join() : ""
  readonly property int seconds: Math.ceil(bug.clockSeconds)
  property string wasFor: ""
  property int had: 0
  readonly property alias fading: fade.running
  onShownForChanged: Qt.callLater(check)
  onSecondsChanged: Qt.callLater(check)
  // Later, once the game and its clock have both changed.
  function check() {
    if (shownFor && shownFor === wasFor && (seconds > had || had - seconds > 2)) fade.restart()
    wasFor = shownFor
    had = seconds
  }
  NumberAnimation { id: fade; target: label; property: "opacity"; from: 0; to: 1; duration: Style.duration(200) }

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
