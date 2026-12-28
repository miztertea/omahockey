import QtQuick
import Quickshell.Io
import "lib/Webhooks.js" as Webhooks

// Sends what there's a notification for to the services that are on, one request
// each. Nothing goes anywhere until one is set up.
Item {
  id: hooks

  required property var config
  required property Notifier words
  required property var kitFor
  // How the last one went, by service: what it answered, 0 if it didn't, or -1
  // while it's under way.
  property var answers: ({})

  function send(kind, game, side, about) {
    const event = describe(kind, game, side, about, false)
    Webhooks.active(config.webhooks).forEach(service => post(service, event))
  }
  // Made up, to one of them, on or not.
  function sendSample(service, kind) {
    if (Webhooks.isReady(config.webhooks, service)) {
      post(service, describe(...words.sample(kind, config.teams), true))
    }
  }

  function describe(kind, game, side, about, isTest) {
    const note = words.write(kind, game, side, about)
    return Webhooks.describe(kind, game, note, kitFor(note.team).primary, isTest)
  }
  function post(service, event) {
    const input = Webhooks.curlConfig(Webhooks.request(service, config.webhooks[service], event))
    note(service, -1)
    poster.createObject(hooks, { service, input })
  }
  function note(service, answer) { answers = Object.assign({}, answers, { [service]: answer }) }

  Component {
    id: poster
    // The address and the token go in by stdin: anyone here can read a command line.
    // It isn't sent on to somewhere else, and tries again if the service is busy.
    Process {
      id: process
      required property string service
      required property string input
      command: ["curl", "-q", "--silent", "--globoff", "--proto", "=http,https", "--max-time", "10",
        "--retry", "2", "--retry-max-time", "30", "--output", "/dev/null", "--write-out", "%{http_code}",
        "--config", "-"]
      running: true
      stdinEnabled: true
      stdout: StdioCollector { id: answer; waitForEnd: true }
      onStarted: { write(input); stdinEnabled = false }
      onExited: Qt.callLater(() => { hooks.note(service, Number(answer.text) || 0); process.destroy() })
    }
  }
}
