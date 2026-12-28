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
    // It isn't sent on to somewhere else. Only a service that says it's too busy gets
    // it again: after any other trouble it may have it already.
    Process {
      id: process
      required property string hook
      required property string input
      property int tries: 3
      command: ["curl", "-q", "--silent", "--globoff", "--proto", "=http,https", "--max-time", "30",
        "--output", "/dev/null", "--write-out", "%{http_code}", "--config", "-"]
      running: true
      stdout: StdioCollector { id: answer; waitForEnd: true }
      onRunningChanged: if (running) stdinEnabled = true
      onStarted: { write(input); stdinEnabled = false }
      onExited: Qt.callLater(() => {
        const code = Number(answer.text) || 0
        if ([429, 503].includes(code) && --tries) { again.start(); return }
        hooks.note(hook, code)
        process.destroy()
      })
      readonly property Timer again: Timer { interval: 3000; onTriggered: process.running = true }
    }
  }
}
