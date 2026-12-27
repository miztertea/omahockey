import QtQuick
import Quickshell
import Quickshell.Io

// A team's radio broadcast. ffmpeg plays it, as Qt's own player waits for the
// hours the station has been on to pass first.
Variants {
  id: radio

  required property string link         // "" for off
  required property string name         // in the sound settings
  property bool quiet: false            // it's live, so there's nothing to pause
  signal missing()                      // ffmpeg isn't installed
  signal failed()

  model: link && !quiet ? [link] : []
  delegate: Process {
    required property string modelData
    running: true
    // Never on without the shell.
    command: ["env", "setpriv", "--pdeathsig", "TERM", "ffmpeg", "-nostdin", "-loglevel", "error",
      "-protocol_whitelist", "https,tls,tcp,crypto", "-i", modelData, "-vn",
      "-f", "pulse", "-name", "OmaHockey", "-stream_name", radio.name, "default"]
    // 127 is for a command there isn't.
    onExited: code => { if (code === 127) radio.missing(); else radio.failed() }
  }
}
