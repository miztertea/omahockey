import QtQuick
import Quickshell.Io

// Runs one command at a time, and hands over what it printed: "" if it failed.
// One that asks the league waits its turn, see Traffic.qml. Asking for something
// else meanwhile takes its place; once it's under way, that does nothing.
Item {
  id: fetch

  property Traffic traffic: null
  property int rank: Traffic.Open
  property bool partial: false          // what came is of use even if some failed
  property bool inLine: false
  readonly property alias sent: process.running
  readonly property bool running: inLine || sent
  signal done(string output)

  property var argv: []
  property int pages: 1

  // Each page, and after it what curl is to add. How much came goes to traffic.
  function get(urls, end = "") {
    const all = [].concat(urls)
    enqueue(["curl", "-fsSL", "--compressed", "--proto", traffic.protocols, "--max-time", "9",
      "--max-filesize", "3000000", "-w", end + "%{stderr}bytes %{size_download} %{url}\n"].concat(all), all.length)
  }
  function enqueue(command, count) {
    if (sent) return
    argv = command
    pages = count
    inLine = true
    traffic.join(fetch)
  }
  // Its turn.
  function send() {
    inLine = false
    run(argv)
  }
  function run(command) {
    if (sent) return
    process.output = process.trouble = ""
    process.command = command
    process.running = true
  }
  Component.onDestruction: if (inLine) traffic.leave(fetch)

  Process {
    id: process
    property string output: ""
    property string trouble: ""
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: process.output = text }
    stderr: StdioCollector { waitForEnd: true; onStreamFinished: process.trouble = text }
    // Later, as a process can't be started again from inside its own exit.
    onExited: code => Qt.callLater(() => {
      if (fetch.traffic) fetch.traffic.heard(fetch, process.trouble)
      fetch.done(code === 0 || fetch.partial ? process.output : "")
    })
  }
}
