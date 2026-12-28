import QtQuick

// Something to look up while somebody wants it: it's fetched when topic names
// it, kept for the next time, and freshened now and then.
Item {
  id: lookup

  property string topic: ""             // "" for nothing
  property var pages: []                // the addresses it takes
  property var read: () => null         // makes a value of what they said, or null
  property int minutes: 10              // it's good for
  property alias traffic: fetch.traffic
  property alias rank: fetch.rank
  readonly property var value: found[topic]?.value ?? null

  property var found: ({})              // by topic: { value, at }
  readonly property int most: 20

  onTopicChanged: Qt.callLater(look)
  Timer { interval: 60000; repeat: true; running: lookup.topic !== ""; onTriggered: lookup.look() }

  function look() {
    if (!topic || fetch.sent || Date.now() - (found[topic]?.at ?? 0) < minutes * 60000) return
    fetch.topic = topic
    fetch.read = read
    // A character that JSON can't have in it ends each page.
    fetch.get(pages[0], pages.slice(1).concat(["-w", "\u001e"]))
  }

  Fetch {
    id: fetch
    property string topic: ""
    property var read: null
    partial: true
    onDone: output => {
      // Closed, or on to another meanwhile: read goes by what's open now, so this can't be read.
      const value = topic === lookup.topic ? read(...output.split("\u001e")) : null
      if (value) {
        const kept = Object.entries(lookup.found).filter(([name]) => name !== topic).slice(1 - lookup.most)
        const latest = {}
        kept.concat([[topic, { value, at: Date.now() }]]).forEach(([name, entry]) => { latest[name] = entry })
        lookup.found = latest
      }
      if (topic !== lookup.topic) lookup.look()
    }
  }
}
