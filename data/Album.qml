import QtQuick
import qs.Commons
import "../lib/Paths.js" as Paths

// The league's pictures, from a copy on disk: see pictures.sh. Whoever shows one
// asks for it, and finds it in saved once it's there.
Item {
  id: album

  required property string cacheDir
  required property string protocols    // for curl
  property var saved: ({})              // by address, the file

  property var asked: ({})              // by address: when
  property var waiting: []
  readonly property int day: 24 * 3600000

  function want(address) {
    if (!address || Date.now() - (asked[address] ?? 0) < day) return
    asked[address] = Date.now()
    waiting.push(address)
    Qt.callLater(next)
  }

  // They're gone from the disk: whoever still shows one asks again.
  function forget() {
    asked = {}
    saved = {}
  }
  function drop(names) {
    const left = Object.assign({}, saved)
    Object.keys(saved).filter(address => names.includes(nameOf(address))).forEach(address => {
      delete asked[address]
      delete left[address]
    })
    saved = left
  }

  // "mugs_nhl_20262027_CAR_8478427.png"
  function nameOf(address) { return address.replace(/^\w+:\/\/[^\/]+\//, "").replace(/[^\w.-]/g, "_") }

  function next() {
    if (fetch.running || !waiting.length) return
    fetch.batch = waiting.splice(0, 40)
    const script = Paths.of(Qt.resolvedUrl("pictures.sh"))
    fetch.run(["sh", script, cacheDir, protocols]
      .concat(...fetch.batch.map(address => [nameOf(address), address])))
  }

  Fetch {
    id: fetch
    property var batch: []
    onDone: output => {
      const names = output.split("\n"), latest = Object.assign({}, album.saved)
      batch.forEach(address => {
        const name = album.nameOf(address)
        if (names.includes(name)) latest[address] = Util.fileUrl(album.cacheDir + "/pictures/" + name)
        // Worth another try in a minute.
        else album.asked[address] = Date.now() - album.day + 60000
      })
      album.saved = latest
      album.next()
    }
  }
}
