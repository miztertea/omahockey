import QtQuick
import "Usage.js" as Usage

// The line everything asked of the league waits in, so that it never gets many
// requests at once, nor takes the whole connection. A live game doesn't wait,
// then comes what somebody has open, its pictures, and what's only kept up to date.
Timer {
  id: traffic

  enum Rank { Live, Open, Picture, Quiet }

  required property string protocols    // for curl
  // The pace of things in ms: 10 seconds, but for the tests.
  required property int beat
  // Pages in a minute, at most. The league doesn't say what it allows.
  property int most: 60

  property var line: []                 // Fetches, in the order they came
  property var sent: []                 // when each page of the last minute was asked for
  property var log: []                  // of the last day, see Usage.js
  property Fetch pictures: null         // under way, one batch at a time
  property real pausedUntil: 0
  property int refusals: 0
  property bool lost: false             // the league can't be reached

  function join(fetch) {
    if (!line.includes(fetch)) line = line.concat(fetch)
    go()
  }
  function leave(fetch) { line = line.filter(other => other !== fetch) }

  // How each went. Too many for the league: nobody asks for a minute, then two,
  // four, up to a quarter of an hour.
  function heard(fetch, trouble) {
    const now = Date.now()
    log = Usage.add(log, trouble, now)
    // As curl has it: no such host, no connection, or no answer in time.
    lost = /^curl: \((6|7|28|35)\)/m.test(trouble)
    if (fetch === pictures) pictures = null
    if (now < pausedUntil) return
    if (!/error: 429/.test(trouble)) { refusals = 0; go(); return }
    pausedUntil = now + Math.min(15, Math.pow(2, refusals)) * 6 * beat
    refusals++
  }

  function isClear({ rank, pages }, now) {
    if (now < pausedUntil) return false
    if (rank === Traffic.Live) return true
    if (rank === Traffic.Open) return sent.length + pages <= most
    if (rank === Traffic.Picture) return !pictures
    return sent.length < most / 2 && now - (sent[sent.length - 1] ?? 0) >= beat / 5
  }

  function go() {
    const now = Date.now()
    // Those still to come are from before the clock was put back.
    sent = sent.filter(at => at > now - 60000 && at <= now)
    for (;;) {
      const next = line.slice().sort((a, b) => a.rank - b.rank)[0]
      if (!next || !isClear(next, now)) return
      leave(next)
      sent = sent.concat(Array(next.pages).fill(now))
      if (next.rank === Traffic.Picture) pictures = next
      next.send()
    }
  }

  interval: beat / 10
  repeat: true
  running: line.length > 0
  onTriggered: go()
}
