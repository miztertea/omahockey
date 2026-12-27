import QtQuick
import "../lib/Paths.js" as Paths

// What's kept on disk: how much, keeping it within bounds, and clearing it. See
// storage.sh.
Item {
  id: storage

  required property string cacheDir
  required property int limit           // MB
  required property int days            // for a picture nobody looks at, 0 for ever
  property var used: null               // in bytes: { pictures, logos, league, free }
  signal cleared()
  signal dropped(var names)             // pictures

  property var pending: []

  onLimitChanged: tidy()
  onDaysChanged: tidy()
  function tidy() { Qt.callLater(ask, "tidy") }
  function clear() { ask("clear") }

  function ask(what) {
    if (!pending.includes(what)) pending.push(what)
    next()
  }
  function next() {
    if (fetch.running || !pending.length) return
    fetch.what = pending.shift()
    const script = Paths.of(Qt.resolvedUrl("storage.sh"))
    fetch.run(["sh", script, cacheDir, fetch.what, limit * 1e6, days])
  }

  Fetch {
    id: fetch
    property string what: ""
    onDone: output => {
      const lines = output.split("\n").map(line => line.split(" "))
      const read = key => Number(lines.find(line => line[0] === key)?.[1] ?? 0)
      const gone = lines.filter(line => line[0] === "gone").map(line => line[1])
      if (output) {
        storage.used = { pictures: read("pictures"), logos: read("logos"), league: read("league"), free: read("free") }
        if (what === "clear") storage.cleared()
        else if (gone.length) storage.dropped(gone)
      }
      storage.next()
    }
  }
}
