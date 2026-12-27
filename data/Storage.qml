import QtQuick

// What's kept on disk: how much, and clearing it. See storage.sh.
Item {
  id: storage

  required property string cacheDir
  property int bytes: -1                // -1 until measured
  signal cleared()

  property var pending: []

  function measure() { ask("measure") }
  function clear() { ask("clear") }

  function ask(what) {
    if (!pending.includes(what)) pending.push(what)
    next()
  }
  function next() {
    if (fetch.running || !pending.length) return
    fetch.what = pending.shift()
    const script = Qt.resolvedUrl("storage.sh").toString().replace("file://", "")
    fetch.run(["sh", script, cacheDir, fetch.what])
  }

  Fetch {
    id: fetch
    property string what: ""
    onDone: output => {
      if (output) {
        storage.bytes = Number(output)
        if (what === "clear") storage.cleared()
      }
      storage.next()
    }
  }
}
