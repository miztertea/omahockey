import QtQuick

// A dot for each shootout attempt, gold for a goal. The first three rounds show
// as dim slots until they're taken; after five, the latest five.
Row {
  id: dots

  required property var bug
  required property var team
  readonly property var attempts: team.attempts
  property real size: 11
  property color takenColor: "#BDBDBD"
  property color emptyColor: "#555555"
  readonly property int count: Math.min(5, Math.max(3, attempts.length))
  readonly property int first: Math.max(0, attempts.length - count)

  spacing: bug.px(size * 0.36)

  Repeater {
    model: dots.count
    delegate: Rectangle {
      required property int index
      readonly property int attempt: dots.first + index
      readonly property bool scored: dots.attempts[attempt] === true
      width: dots.bug.px(dots.size); height: width; radius: width / 2
      color: scored ? dots.bug.gold : "transparent"
      border.width: scored ? 0 : Math.max(1, dots.bug.px(1.5))
      border.color: attempt < dots.attempts.length ? dots.takenColor : dots.emptyColor
    }
  }
}
