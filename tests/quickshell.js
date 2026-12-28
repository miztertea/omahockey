// Runs the plugin's QML in a Quickshell of its own. The QML can say things:
//   root.say("goal", { ... })
const fs = require("node:fs"), os = require("node:os"), path = require("node:path")
const { spawn } = require("node:child_process")

const root = path.join(__dirname, "..")
const omarchyShell = path.join(process.env.OMARCHY_PATH || "/usr/share/omarchy", "shell")

const scratch = fs.mkdtempSync(path.join(os.tmpdir(), "omahockey-"))
process.on("exit", () => fs.rmSync(scratch, { recursive: true, force: true }))

// How many to run side by side: they go by the clock, so nobody may be short of time.
const atOnce = Math.ceil(os.availableParallelism() / 2)
process.setMaxListeners(0)

// For a Feed: ask this server in place of the NHL, keep the cache apart, and
// don't hold anything back.
// prefix is "feed." for a Service, which has one inside.
function feedOptions(base, { cache = "cache", beat = 10000, settings = {}, prefix = "" }) {
  return `settings: (${JSON.stringify({ delay: 0, ...settings })})
    ${prefix}api: "${base}/v1/"; ${prefix}videoApi: "${base}/videos"
    ${prefix}almanac.statsApi: "${base}/stats/"; ${prefix}almanac.recordsApi: "${base}/records/"
    ${prefix}almanac.storyApi: "${base}/stories"; ${prefix}logoBase: "${base}/logo/"
    ${prefix}protocols: "=http"
    ${prefix}cacheDir: "${scratch}/${cache}"; ${prefix}beat: ${beat}`
}

// onSaid(name, value) hears each thing as it's said. screen puts it on the real
// screen, with Omarchy's modules. imports are more of the plugin's files, as
// '"lib/Settings.js" as Settings'. Gives { exited, stop }, where exited resolves
// to the lines that look like trouble.
function run(qml, { screen = false, env: more = {}, imports = [], onSaid = () => {} } = {}) {
  const dir = fs.mkdtempSync(path.join(scratch, "run-"))
  fs.writeFileSync(path.join(dir, "shell.qml"), `import QtQuick
import Quickshell
import qs.Commons as Commons
import "file://${root}"
import "file://${root}/data"
import "file://${root}/menu"
import "file://${root}/scorebug"
${imports.map(file => "import " + file.replace("\"", `"file://${root}/`)).join("\n")}
ShellRoot {
  id: root
  function say(name, value) { console.log("@@" + JSON.stringify([name, value])) }
  ${qml}
}`)
  // Offscreen the feed and the director need nothing of Omarchy's, but the
  // files beside them do.
  fs.readdirSync(omarchyShell).filter(file => file !== "shell.qml")
    .forEach(file => fs.symlinkSync(path.join(omarchyShell, file), path.join(dir, file)))

  const env = { ...process.env, ...(!screen && { QT_QPA_PLATFORM: "offscreen" }), ...more }
  const child = spawn("qs", ["-p", dir, "--no-color"], { env })
  process.on("exit", () => child.kill())
  const log = []
  let rest = ""
  const hear = chunk => {
    const lines = (rest + chunk).split("\n")
    rest = lines.pop()
    for (const line of lines) {
      const at = line.indexOf("@@")
      if (at < 0) log.push(line)
      else onSaid(...JSON.parse(line.slice(at + 2)))
    }
  }
  child.stdout.on("data", hear)
  child.stderr.on("data", hear)
  const trouble = line => /ERROR|Error:|Cannot |Binding loop|WARN.*\.(qml|js)/.test(line)
    // Of there being no Hyprland, where that's so.
    && !/HYPRLAND_INSTANCE_SIGNATURE/.test(line)
    // Of the plugin being outside this shell's folder.
    && !line.includes("quickshell.qmlscanner")
  return {
    stop: () => child.kill(),
    exited: new Promise(resolve => child.on("exit", () => resolve(log.filter(trouble))))
  }
}

module.exports = { run, feedOptions, scratch, atOnce }
