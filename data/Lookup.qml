import QtQuick
import Quickshell.Io

// Something to look up while somebody wants it: it's fetched when topic names
// it, kept for the next time, and freshened now and then.
Item {
  id: lookup

  property string topic: ""             // "" for nothing
  property bool open: true              // or only shown as it was
  property var pages: topic => []       // the addresses it takes
  property var read: () => null         // makes a value of what they said, or null
  property real minutes: 10             // it's good for
  property int retry: 60000
  property alias traffic: fetch.traffic
  property int rank: Traffic.Open
  // Topics somebody is likely to open, to have by then: good for half a day, but not
  // from before earlySince.
  property var early: []
  property int earlyRank: Traffic.Quiet
  property real earlySince: 0
  // Keeps them on disk too, in files that start with this. Only for a read that
  // needs nothing but the pages.
  property string file: ""
  readonly property var value: found[topic]?.value ?? null

  property var found: ({})              // by topic: { value, at }
  property var tried: ({})              // by topic, when it was last asked for
  readonly property int most: 20

  onTopicChanged: { delete tried[topic]; Qt.callLater(look) }
  onOpenChanged: Qt.callLater(look)
  onEarlyChanged: Qt.callLater(look)
  Timer {
    interval: lookup.retry; repeat: true
    running: lookup.open && lookup.topic !== "" || lookup.early.length > 0
    onTriggered: lookup.look()
  }

  function isDue(name) {
    const { at } = found[name] ?? { at: 0 }, now = Date.now(), isOpen = name === topic && open
    // Nobody is waiting for what isn't open: a minute at the soonest.
    if (now - (tried[name] ?? 0) < 0.9 * (isOpen ? retry : Math.max(retry, 6 * traffic.beat))) return false
    return isOpen ? now - at >= minutes * 60000 : at < earlySince || now - at >= 12 * 3600000
  }

  function look() {
    const names = [topic].concat(early).filter(Boolean)
    names.forEach(recall)
    if (fetch.sent) return
    const next = [open ? topic : ""].concat(early).find(name => name && isDue(name))
    if (!next) return
    fetch.topic = next
    fetch.read = read
    fetch.rank = open && next === topic ? rank : earlyRank
    // A character that JSON can't have in it ends each page.
    fetch.get(pages(next), "\u001e")
  }

  function keep(name, value, at) {
    const kept = Object.entries(found).filter(([other]) => other !== name).slice(1 - most)
    const latest = {}
    kept.concat([[name, { value, at }]]).forEach(([other, entry]) => { latest[other] = entry })
    found = latest
  }

  // From disk, as it came: it's read, and so checked, like anything from the league.
  function recall(name) {
    if (!file || found[name] || !/^\w+$/.test(name)) return
    disk.path = file + name
    const [at, ...output] = disk.text().split("\u001e"), value = at ? read(...output) : null
    if (value) keep(name, value, Number(at) <= Date.now() ? Number(at) : 0)
  }
  FileView { id: disk; blockLoading: true; blockWrites: true; printErrors: false }

  Fetch {
    id: fetch
    property string topic: ""
    property var read: null
    partial: true
    onDone: output => {
      lookup.tried[topic] = Date.now()
      // Closed, or on to another meanwhile: read can go by what's open now, so this can't be read.
      const value = lookup.file || topic === lookup.topic ? read(...output.split("\u001e")) : null
      if (value) {
        const at = Date.now()
        lookup.keep(topic, value, at)
        if (lookup.file && /^\w+$/.test(topic)) {
          disk.path = lookup.file + topic
          disk.setText([at, output].join("\u001e"))
        }
      }
      lookup.look()
    }
  }
}
