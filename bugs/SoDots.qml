import QtQuick

// Shootout: one dot per attempt, gold for a goal; the first three rounds
// show as dim slots until they're taken. The latest five after that.
Row {
  id: dots
  required property var bug
  property var attempts: []
  property real dot: 11
  property color taken: "#BDBDBD"
  property color empty: "#555555"
  spacing: Math.round(dot * 0.36 * bug.u)
  Repeater {
    model: Math.min(5, Math.max(3, dots.attempts.length))
    delegate: Rectangle {
      required property int index
      readonly property int at: Math.max(0, dots.attempts.length - Math.min(5, Math.max(3, dots.attempts.length))) + index
      readonly property bool done: at < dots.attempts.length
      readonly property bool scored: done && dots.attempts[at] === true
      width: Math.round(dots.dot * dots.bug.u); height: width; radius: width / 2
      color: scored ? dots.bug.gold : "transparent"
      border.width: scored ? 0 : Math.max(1, Math.round(1.5 * dots.bug.u))
      border.color: done ? dots.taken : dots.empty
    }
  }
}
