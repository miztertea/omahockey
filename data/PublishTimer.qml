import QtQuick

// When to look at a live feed again: just after its next copy is due. Asking
// sooner gets the same one, for nothing. Later, it isn't here by the time the
// delay is over: with 25 seconds and a copy every 20, there are 5 to spare.
//
// A stamped copy says exactly when. In a recorded evening the next was always
// there 0.75 seconds later, so that's 1 to 1.75, partly random so that
// everybody's don't arrive at the same instant. Every reply sets the next look
// anew, so it can't drift.
//
// Without a stamp the time left may count from when we asked: leaning late, each
// look would be a little later than the last, all game long. So then it leans
// early. Too soon after all, it asks once more.
Timer {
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
    else {
      const lean = reply.isStamped ? 0.1 + 0.075 * Math.random() : 0.03 + 0.05 * Math.random()
      interval = Math.max(beat * 0.5, reply.left * 1000 + beat * lean)
    }
    restart()
    return !repeat
  }
}
