// The real Service.qml's radio: whose broadcast is on, whatever the scorebug shows.
const { describe, test } = require("node:test"), assert = require("node:assert/strict")
const path = require("node:path")
const { run, feedOptions, atOnce } = require("../quickshell")
const { IDS, openLeague } = require("./league")

const CAR = "https://example.invalid/car.m3u8", DAL = "https://example.invalid/dal.m3u8"

// Runs steps, each some ms in, and gives what they said, with the notices sent
// and how often each page was asked for.
async function listen(cache, teams, steps) {
  const league = await openLeague(), said = []
  const timers = Object.entries(steps).map(([ms, step]) =>
    `Timer { interval: ${ms}; running: true; onTriggered: { ${step} } }`)
  const shell = run(`
  Feed { id: league; listening: tuner.busy ? tuner.game : ""
    ${feedOptions(league.base, { beat: 400, settings: { teams }, cache })} }
  Director { id: director; feed: league; onNotice: (kind, game) => root.say("notice", [kind, game.id]) }
  Tuner { id: tuner; feed: league; second: 5 }
  ${timers.join("\n")}`, { onSaid: (name, value) => said.push(value) })
  assert.deepEqual(await shell.exited, [])
  league.stop()
  return { said, looks: league.looks }
}

describe("the radio", { concurrency: atOnce, timeout: 60000 }, () => {
  test("is our own team's, or that of whoever has one", async () => {
    const { said } = await listen("booths", ["CAR"], {
      1500: `for (const side of ["", "away"]) { tuner.tune("${IDS.car}", side); root.say("", [tuner.side, tuner.link]) }
        tuner.stop(); root.say("", tuner.link); Qt.quit()`
    })
    assert.deepEqual(said, [["home", CAR], ["home", CAR], ""])
  })

  test("goes on past the final, when the league's link is gone", async () => {
    const { said } = await listen("final", ["CAR"], {
      1500: `tuner.tune("${IDS.car}", "")`,
      8000: "root.say('', [tuner.reading.state, tuner.reading.radio.home, tuner.link]); Qt.quit()"
    })
    assert.deepEqual(said, [["FINAL", "", CAR]])
  })

  test("a game that isn't on the scorebug, and nobody follows", async () => {
    const { said, looks } = await listen("other", ["CAR"], {
      800: `tuner.tune("${IDS.dal}", "")`,
      2200: "root.say('', [tuner.link, league.currentId]); tuner.stop()",
      2400: `root.say("", [!!tuner.reading, "${IDS.dal}" in league.calls])`,
      4500: "Qt.quit()"
    })
    assert.deepEqual(said, [[DAL, IDS.car], [false, true]], "without a notice, and with its plays kept")
    assert.ok(looks[`gamecenter/${IDS.dal}/play-by-play`] >= 2)
    assert.ok(looks[`gamecenter/${IDS.dal}/play-by-play`] <= 6, "only while it's on")
  })

  test("tries again when it drops, less and less often, and then gives up", async () => {
    const { said } = await listen("drops", ["CAR"], {
      1500: `let tries = 0
        tuner.linkChanged.connect(() => { if (tuner.link) { tries++; Qt.callLater(tuner.drop) } })
        tuner.failureChanged.connect(() => Qt.callLater(() => {
          root.say("", [tries, tuner.trouble, tuner.on]); Qt.quit()
        }))
        tuner.tune("${IDS.car}", "")`
    })
    assert.deepEqual(said, [[9, "failed", false]])
  })

  test("a signal that holds counts as new, and stopping ends the wait", async () => {
    const { said } = await listen("holds", ["CAR"], {
      1500: `tuner.tune("${IDS.car}", ""); tuner.drop(); root.say("", tuner.trouble)`,
      1700: "root.say('', [tuner.drops, !!tuner.link])",
      2300: "root.say('', tuner.drops); tuner.drop(); tuner.stop(); root.say('', [tuner.trouble, tuner.link])",
      2600: "root.say('', tuner.on); Qt.quit()"
    })
    assert.deepEqual(said, ["again", [1, true], 0, ["", ""], false])
  })

  // It used to go around in circles: the page picks the game to read, and the
  // readings are what it picks by.
  test("its page settles on a game", async () => {
    const league = await openLeague(), said = []
    const shell = run(`
    property bool open: false
    property int picks: 0
    Commons.Translations { id: words; directory: "file://${path.join(__dirname, "../../i18n")}" }
    Feed { id: league; listening: page.item?.eyed ?? ""
      ${feedOptions(league.base, { beat: 400, settings: { teams: ["CAR"] }, cache: "page" })} }
    Tuner { id: tuner; feed: league }
    Item { width: 1050; height: 640
      Loader { id: page; width: 1050; active: root.open
        sourceComponent: RadioTab { strings: words; feed: league; radio: tuner
          onEyedChanged: root.picks++ } }
    }
    Timer { interval: 1000; running: true; onTriggered: root.open = true }
    Timer { interval: 4000; running: true; onTriggered: {
      root.say("picks", root.picks); Qt.quit()
    } }`, { onSaid: (name, value) => said.push(value) })
    const isLogo = line => line.includes("Error decoding") // the test's aren't pictures
    assert.deepEqual((await shell.exited).filter(line => !isLogo(line)), [])
    league.stop()
    assert.ok(said[0] >= 1 && said[0] <= 2, `${said[0]} picks`)
  })

  test("says so if there's none, and next time picks the likely one", async () => {
    const { said } = await listen("none", ["CAR", "BOS"], {
      1500: `root.say("", tuner.likely()); tuner.tune("${IDS.bos}", "")`,
      3000: "root.say('', tuner.trouble); tuner.stop(); root.say('', tuner.likely()); Qt.quit()"
    })
    assert.deepEqual(said, [IDS.car, "none", IDS.bos])
  })
})
