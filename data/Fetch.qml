import QtQuick
import Quickshell.Io

// Runs one command at a time, and hands over what it printed: "" if it failed.
// Asking again meanwhile does nothing.
Process {
  id: fetch

  property string protocols: "=https"
  property bool partial: false          // what came is of use even if some failed
  property string output: ""
  signal done(string output)

  // options are more of curl's own, and more addresses.
  function get(url, options = []) {
    run(["curl", "-fsSL", "--compressed", "--proto", protocols, "--max-time", "9",
      "--max-filesize", "3000000", url].concat(options))
  }
  function run(argv) {
    if (running) return
    output = ""
    command = argv
    running = true
  }

  stdout: StdioCollector { waitForEnd: true; onStreamFinished: fetch.output = text }
  // Later, as a process can't be started again from inside its own exit.
  onExited: code => Qt.callLater(() => fetch.done(code === 0 || fetch.partial ? fetch.output : ""))
}
