import QtQuick

// What every design tells ScoreBug about itself, so the banners, tabs, lists
// and clicks work the same on all of them. A design draws every situation:
// before a game, live, intermission, shootout, final, and the next game
// (bug.nextMode, with no scores).
Item {
  required property var bug
  function px(n) { return bug.px(n) }

  // The Score items, which ScoreBug sets glowing.
  required property var awayScore
  required property var homeScore

  // Each team's part, which the power-play tab hangs under.
  property real awayX: 0
  property real awayW: 0
  property real homeX: 0
  property real homeW: 0
  property real middle: width / 2
  // Whether the tab may grow past its team's part to fit its text.
  property bool tabGrows: true

  // The main body, without anything that sticks out of it.
  property real bodyY: 0
  property real bodyH: height
  readonly property real listButtonW: bug.hasList ? px(40) : 0
}
