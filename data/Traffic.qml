import QtQuick

// The line everything asked of the league waits in, so that it never gets many
// requests at once. A live game doesn't wait, then comes what somebody has
// open, and what's only kept up to date fits in between.
Timer {
  id: traffic

  enum Rank { Live, Open, Quiet }

  required property string protocols    // for curl
  // The pace of things in ms: 10 seconds, but for the tests.
  required property int beat
  // Pages in a minute, at most. The league doesn't say what it allows.
  property int most: 60

  property var line: []                 // Fetches, in the order they came
  property var sent: []                 // when each page of the last minute was asked for
  property real pausedUntil: 0
  property int refusals: 0

  function join(fetch) {
    if (!line.includes(fetch)) line = line.concat(fetch)
    go()
  }
  function leave(fetch) { line = line.filter(other => other !== fetch) }

  // How each went. Too many for the league: nobody asks for a minute, then two,
  // four, up to a quarter of an hour.
  function heard(isRefused) {
    const now = Date.now()
    if (now < pausedUntil) return
    if (!isRefused) { refusals = 0; return }
    pausedUntil = now + Math.min(15, Math.pow(2, refusals)) * 6 * beat
    refusals++
  }

  function isClear(rank, now) {
    if (now < pausedUntil) return false
    if (rank === Traffic.Live) return true
    if (rank === Traffic.Open) return sent.length < most
    return sent.length < most / 2 && now - (sent[sent.length - 1] ?? 0) >= beat / 5
  }

  function go() {
    const now = Date.now()
    sent = sent.filter(at => at > now - 60000)
    for (;;) {
      const next = line.slice().sort((a, b) => a.rank - b.rank)[0]
      if (!next || !isClear(next.rank, now)) return
      leave(next)
      sent = sent.concat(Array(next.pages).fill(now))
      next.send()
    }
  }

  interval: beat / 10
  repeat: true
  running: line.length > 0
  onTriggered: go()
}
