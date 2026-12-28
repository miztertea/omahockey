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
  property var levels: []               // how loud it is, from low to high, each 0 to 1
  signal missing()                      // ffmpeg isn't installed
  signal failed()

  // The sound goes to the speakers, and in five bands past a meter that prints
  // each one's level in dB, ten times a second.
  readonly property string meter: "asplit[out][in];[in]aresample=16000,aformat=channel_layouts=mono,"
    + "acrossover=split=250 700 1600 3200[a][b][c][d][e];"
    + "[a][b][c][d][e]amerge=inputs=5,asetnsamples=1600,"
    + "astats=metadata=1:reset=1:measure_perchannel=RMS_level:measure_overall=none,"
    + "ametadata=print:file=-:direct=1,anullsink"

  model: link && !quiet ? [link] : []
  delegate: Process {
    required property string modelData
    property var heard: []
    property var ahead: []
    running: true
    // Never on without the shell, and over when nothing has come in for 10 seconds.
    command: ["env", "setpriv", "--pdeathsig", "TERM", "ffmpeg", "-nostdin", "-loglevel", "error",
      "-rw_timeout", 10000000, "-protocol_whitelist", "https,tls,tcp,crypto", "-i", modelData,
      "-filter_complex", radio.meter, "-map", "[out]",
      "-f", "pulse", "-buffer_duration", 1000, "-name", "OmaHockey", "-stream_name", radio.name, "default"]
    // Speech is mostly between -50 and -15 dB. What's measured is heard once it's
    // through the second in the buffer, 11 readings later.
    stdout: SplitParser {
      onRead: line => {
        const level = /RMS_level=(.+)/.exec(line)
        if (!level) return
        heard.push(Math.max(0, Math.min(1, (parseFloat(level[1]) + 50) / 35)) || 0)
        if (heard.length < 5) return
        ahead.push(heard)
        heard = []
        if (ahead.length > 11) radio.levels = ahead.shift()
      }
    }
    // 127 is for a command there isn't.
    onExited: code => { if (code === 127) radio.missing(); else radio.failed() }
    Component.onDestruction: radio.levels = []
  }
}
