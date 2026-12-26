import QtQuick

// When to look at a live feed again: as its next copy is due. Asking sooner
// gets the same one, and asking later is late with a goal.
//
// The time left comes in whole seconds, and may count from when we asked. So
// this leans early, and asks once more if that was too soon: leaning late, each
// look would be a little later than the last, all game long. The lean is partly
// random, so that everybody's don't arrive at the same instant.
Timer {
  id: timer

  // The pace of things in ms: 10 seconds, but for the tests.
  required property int beat
  // When to look again if the league doesn't say.
  property int fallback: beat

  property string tag: ""       // the copy we have
  property bool timed: false    // the last look was at a time set here
  property bool retried: false
  signal due()

  onTriggered: { timed = true; due() }

  // Sets the next look by a reply from Reply.js. False if it's a copy we had.
  function heard(reply) {
    const repeat = timed && reply.tag !== "" && reply.tag === tag
    timed = false
    tag = reply.tag
    retried = repeat && !retried
    if (retried) interval = 1000 + beat * 0.05
    else if (reply.left < 0) interval = fallback
    // Never in a hurry, whatever the league says.
    else interval = Math.max(beat * 0.5, reply.left * 1000 + beat * (0.03 + 0.05 * Math.random()))
    restart()
    return !repeat
  }
}
