// The clips and the radio on a computer without what plays them: both have to
// end up in the browser.
const { describe, test } = require("node:test"), assert = require("node:assert/strict")
const { execFileSync } = require("node:child_process"), fs = require("node:fs"), path = require("node:path")
const { run, scratch, atOnce } = require("../quickshell"), { root } = require("../load")

// A PATH with only these on it, and a browser that only writes down what it's
// asked to open.
function computer(name, scripts = {}) {
  const bin = path.join(scratch, name), opened = path.join(bin, "opened")
  fs.mkdirSync(bin)
  for (const tool of ["qs", "env", "sh", "bash", "setpriv"]) {
    fs.symlinkSync(execFileSync("which", [tool], { encoding: "utf8" }).trim(), path.join(bin, tool))
  }
  const all = { "xdg-open": `echo "$1" >> '${opened}'`, ...scripts }
  for (const [tool, script] of Object.entries(all)) {
    fs.writeFileSync(path.join(bin, tool), "#!/bin/sh\n" + script + "\n", { mode: 0o755 })
  }
  // A home of its own too, as links are opened from a login shell.
  const read = () => fs.existsSync(opened) ? fs.readFileSync(opened, "utf8").trim() : ""
  return { env: { PATH: bin, HOME: bin }, opened: read }
}

const clipIn = plugin => `
  QtObject {
    id: bug
    property real unit: 1
    property real lettering: 1
    property real volume: 1
    property bool muted: false
    property string waiting: ""
    property QtObject strings: QtObject { function t(key) { return key } }
    function px(n) { return n }
  }
  Item {
    id: panel
    width: 640
    Component.onCompleted: {
      const clip = Qt.createComponent("file://${plugin}/scorebug/panel/Clip.qml")
      if (clip.status !== Component.Ready) console.log("ERROR " + clip.errorString())
      const video = clip.createObject(panel, { bug, video: "6410207922112" })
      const say = () => root.say("trouble", video.trouble)
      if (video.trouble) say()
      video.troubleChanged.connect(say)
    }
  }
  Timer { interval: 2000; running: true; onTriggered: Qt.quit() }`
const RADIO = `
  Radio { link: "https://example.invalid/car.m3u8"; name: "CAR"
    onMissing: root.say("trouble", "missing"); onFailed: root.say("trouble", "failed") }
  Timer { interval: 1500; running: true; onTriggered: Qt.quit() }`

async function troubles(qml, { env }, expected = /^$/) {
  const said = []
  const shell = run(qml, { env, onSaid: (name, value) => said.push(value) })
  assert.deepEqual((await shell.exited).filter(line => !expected.test(line)), [])
  return said
}

describe("without the players", { concurrency: atOnce, timeout: 20000 }, () => {
  test("a clip opens in the browser without yt-dlp", async () => {
    const bare = computer("no-yt-dlp")
    assert.deepEqual(await troubles(clipIn(root), bare), ["elsewhere"])
    assert.match(bare.opened(), /^https:\/\/players\.brightcove\.net\/.*videoId=6410207922112$/)
  })

  test("and without Qt's multimedia", async () => {
    const bare = computer("no-multimedia"), copy = path.join(scratch, "plugin")
    for (const dir of ["scorebug", "lib", "data"]) {
      fs.cpSync(path.join(root, dir), path.join(copy, dir), { recursive: true })
    }
    const player = path.join(copy, "scorebug/panel/Player.qml")
    fs.writeFileSync(player, fs.readFileSync(player, "utf8").replace("import QtMultimedia", "import NotInstalled"))
    assert.deepEqual(await troubles(clipIn(copy), bare, /"NotInstalled" is not installed/), ["elsewhere"])
    assert.match(bare.opened(), /videoId=6410207922112$/)
  })

  test("a clip that won't play says so, and opens nothing by itself", async () => {
    const broken = computer("bad-yt-dlp", { "yt-dlp": "exit 1" })
    assert.deepEqual([await troubles(clipIn(root), broken), broken.opened()], [["failed"], ""])
  })

  test("the radio knows a missing ffmpeg from a bad station", async () => {
    assert.deepEqual(await troubles(RADIO, computer("no-ffmpeg")), ["missing"])
    assert.deepEqual(await troubles(RADIO, computer("bad-station", { ffmpeg: "exit 1" })), ["failed"])
  })
})
