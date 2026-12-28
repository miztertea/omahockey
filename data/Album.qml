import QtQuick
import qs.Commons
import "../lib/Paths.js" as Paths

// The league's pictures, from a copy on disk: see pictures.sh. Whoever shows one
// asks for it, and finds it in saved once it's there.
Item {
  id: album

  required property string cacheDir
  required property Traffic traffic
  property var saved: ({})              // by address, the file

  property var asked: ({})              // by address: when
  property var waiting: []              // to be looked for on disk
  property var missing: []              // and to be fetched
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

  readonly property string script: Paths.of(Qt.resolvedUrl("pictures.sh"))
  function argv(protocols, batch) {
    return ["sh", script, cacheDir, protocols].concat(...batch.map(address => [nameOf(address), address]))
  }

  // Those on disk are there at once. The rest, and any that's been there for a
  // while, wait in line, a few at a time.
  function next() {
    if (!disk.running && waiting.length) {
      disk.batch = waiting.splice(0, 100)
      disk.run(argv("", disk.batch))
    }
    if (!fetch.running && missing.length) {
      fetch.batch = missing.splice(0, 10)
      fetch.enqueue(argv(traffic.protocols, fetch.batch), 0)
    }
  }
  // Takes in what the script said, and gives the ones that have to be fetched.
  function keep(batch, output) {
    const said = output.split("\n"), latest = Object.assign({}, saved)
    const found = batch.filter(address => [nameOf(address), nameOf(address) + " old"].some(line => said.includes(line)))
    found.forEach(address => { latest[address] = Util.fileUrl(cacheDir + "/pictures/" + nameOf(address)) })
    if (found.length) saved = latest
    return batch.filter(address => !said.includes(nameOf(address)))
  }

  Fetch {
    id: disk
    property var batch: []
    onDone: output => {
      album.missing = album.missing.concat(album.keep(batch, output))
      album.next()
    }
  }
  Fetch {
    id: fetch
    property var batch: []
    traffic: album.traffic; rank: Traffic.Picture
    onDone: output => {
      // Worth another try in a minute.
      album.keep(batch, output).forEach(address => { album.asked[address] = Date.now() - album.day + 60000 })
      album.next()
    }
  }
}
