import QtQuick

// What every design tells ScoreBug about itself, so the banners, tabs, lists
// and clicks work the same on all of them. A design draws every state: before
// a game, live, intermission, shootout, final, and the next game (nextMode,
// with no scores).
Item {
  required property var bug
  readonly property real u: bug.u
  // Each team's part, which the power-play tab hangs under.
  property real awayX: 0
  property real awayW: 0
  property real homeX: 0
  property real homeW: 0
  property real middle: width / 2
  // The tab may grow past its team's part to fit its text.
  property bool tabGrows: true
  property real tabY: bodyY + bodyH
  // The main body, without anything that sticks out of it.
  property real bodyY: 0
  property real bodyH: height
  property var awayScore: null          // Score items
  property var homeScore: null
  property real listW: bug.hasList ? Math.round(40 * u) : 0
}
