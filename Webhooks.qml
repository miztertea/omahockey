import QtQuick
import Quickshell.Io
import "lib/Webhooks.js" as Webhooks

// Sends a notification to a webhook. Nothing goes anywhere until one is set up.
Item {
  id: hooks

  required property var config
  required property Notifier words
  required property var kitFor
  // How the last one went, by webhook: what it answered, 0 if it didn't, or -1
  // while it's under way.
  property var answers: ({})

  function send(hook, kind, game, side, about, isTest = false) {
    const lines = words.write(kind, game, side, about, hook)
    const event = Webhooks.describe(kind, game, lines, kitFor(lines.team).primary, isTest)
    note(hook.id, -1)
    poster.createObject(hooks, { hook: hook.id, input: Webhooks.curlConfig(Webhooks.request(hook, event)) })
  }
  // Made up, on or not.
  function sendSample(hook, kind) { send(hook, ...words.sample(kind, config.teams), true) }
  function note(id, answer) { answers = Object.assign({}, answers, { [id]: answer }) }

  Component {
    id: poster
    // The address and the token go in by stdin: anyone here can read a command line.
    // It isn't sent on to somewhere else, and tries again if the service is busy. Not
    // if it's only slow, or the same could come twice.
    Process {
      id: process
      required property string hook
      required property string input
      command: ["curl", "-q", "--silent", "--globoff", "--proto", "=http,https", "--max-time", "30",
        "--retry", "2", "--retry-max-time", "30", "--output", "/dev/null", "--write-out", "%{http_code}",
        "--config", "-"]
      running: true
      stdinEnabled: true
      stdout: StdioCollector { id: answer; waitForEnd: true }
      onStarted: { write(input); stdinEnabled = false }
      onExited: Qt.callLater(() => { hooks.note(hook, Number(answer.text) || 0); process.destroy() })
    }
  }
}
