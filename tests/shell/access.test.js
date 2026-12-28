// The menu with the keyboard alone, and the scorebug with animations off.
const { test } = require("node:test"), assert = require("node:assert/strict")
const { root, load } = require("../load"), { run } = require("../quickshell")
const Spring = load("tests/spring.js")

const GAMES = [["VGK", "SEA"], ["DAL", "STL"]].map(([away, home], i) => ({
  id: "202602080" + i, away, home, start: Date.now() + 3600000, tbd: false, extra: "", awayScore: 0, homeScore: 0,
  arena: "", tv: [], state: "FUT"
}))

test("Tab gets to every game, bell and series, and Return does what a click would", { timeout: 60000 }, async () => {
  const said = []
  const shell = run(`
  Commons.Translations { id: words; directory: "file://${root}/i18n" }
  Traffic { id: line; protocols: "=file"; beat: 10000 }
  readonly property var album: Album { cacheDir: ""; traffic: line }
  readonly property var feed: ({
    config: Settings.read({ teams: ["CAR"] }), now: Date.now(), records: {}, following: true, season: { today: "" },
    kit: () => ({ logo: "", primary: "#CE1126", accent: "#FFFFFF" }), oldKit: () => root.feed.kit(),
    lineOf: game => Schedule.line(game), whyEmpty: (isKnown, none) => none,
    nextGames: [], results: [], leagueGames: ${JSON.stringify(GAMES)}, playoffs: ${JSON.stringify(Spring.playoffs())},
    album, traffic: line, api: "", almanac: { recordsApi: "" }
  })
  FloatingWindow {
    implicitWidth: 1240; implicitHeight: 1500
    Column {
      Keys.onPressed: event => { event.accepted = playoffs.press(event) }
      ScheduleTab {
        id: schedule
        width: 1000
        strings: words; feed: root.feed; board: []
        onPicked: id => root.say("did", "open " + id)
        onRung: id => root.say("did", "bell " + id)
        onCalendarAsked: root.say("did", "calendar")
      }
      PlayoffsTab {
        id: playoffs
        width: 1200; room: 680
        strings: words; feed: root.feed
        onLookingChanged: if (looking) root.say("did", "series " + looking)
      }
    }
    TestCase { id: fingers; when: false }
  }
  function walk() {
    const focused = () => schedule.Window.activeFocusItem, seen = []
    schedule.nextItemInFocusChain().forceActiveFocus()
    while (!seen.includes(focused())) {
      const item = focused()
      seen.push(item)
      if (item !== schedule) fingers.keyClick(Qt.Key_Return)
      if (playoffs.looking) {
        fingers.keyClick(Qt.Key_Escape)
        root.say("back", !playoffs.looking && focused() === item)
      }
      fingers.keyClick(Qt.Key_Tab)
    }
  }
  Timer { interval: 1500; running: true; onTriggered: {
    playoffs.goTo(2006)
    Qt.callLater(() => { root.walk(); Qt.quit() })
  } }`, {
    imports: ["QtTest", '"lib/Settings.js" as Settings', '"data/Schedule.js" as Schedule'],
    onSaid: (name, value) => said.push([name, value])
  })
  assert.deepEqual(await shell.exited, [])
  const did = said.filter(([name]) => name === "did").map(([, value]) => value)
  for (const { id } of GAMES) assert.ok(did.includes("open " + id) && did.includes("bell " + id), did.join())
  assert.ok(did.includes("calendar"))
  const series = did.filter(what => what.startsWith("series"))
  assert.equal(new Set(series).size, 15, "all of that spring")
  assert.ok(said.filter(([name]) => name === "back").every(([, isBack]) => isBack), "and back to where it was")
})

test("the calendar is one stop for Tab, and the arrows take the keyboard along", { timeout: 20000 }, async () => {
  const said = []
  const shell = run(`
  Commons.Translations { id: words; directory: "file://${root}/i18n" }
  readonly property var feed: ({
    config: Settings.read({ teams: ["CAR"] }), now: new Date(2026, 11, 9, 12).getTime(), following: true,
    kit: () => ({ logo: "", primary: "#CE1126", accent: "#FFFFFF" }), readings: {}, others: {}, games: [],
    whyEmpty: () => "loading", leagueGames: [], records: {}, lineOf: game => game,
    season: { days: {}, games: [], end: "", today: "", span: null, knows: () => false, reach: () => {} }
  })
  FloatingWindow {
    implicitWidth: 1000; implicitHeight: 800
    Item {
      Keys.onPressed: event => { event.accepted = calendar.press(event) }
      CalendarTab { id: calendar; width: 1000; strings: words; feed: root.feed }
    }
    TestCase { id: fingers; when: false }
  }
  // The day the keyboard is on, or 0.
  function at() { const { ms } = calendar.Window.activeFocusItem; return ms ? new Date(ms).getDate() : 0 }
  property var keys: [Qt.Key_Right, Qt.Key_Down, Qt.Key_L, Qt.Key_PageDown, Qt.Key_Home]
  Timer { interval: 700; running: true; onTriggered: {
    const seen = []
    calendar.nextItemInFocusChain().forceActiveFocus()
    while (!seen.includes(calendar.Window.activeFocusItem)) {
      seen.push(calendar.Window.activeFocusItem)
      if (at()) root.say("stop", at())
      fingers.keyClick(Qt.Key_Tab)
    }
    while (!at()) fingers.keyClick(Qt.Key_Tab)
    press.start()
  } }
  Timer { id: press; interval: 100; repeat: true; onTriggered: {
    if (!root.keys.length) return Qt.quit()
    fingers.keyClick(root.keys.shift())
    Qt.callLater(() => Qt.callLater(() => root.say("at", at())))
  } }`, {
    imports: ["QtTest", '"lib/Settings.js" as Settings'],
    onSaid: (name, value) => said.push([name, value])
  })
  assert.deepEqual(await shell.exited, [])
  assert.deepEqual(said, [["stop", 9], ["at", 10], ["at", 17], ["at", 18], ["at", 1], ["at", 9]])
})

test("with animations off, a goal is up as long", { timeout: 20000 }, async () => {
  const goal = async isStill => {
    const said = {}
    const shell = run(`
    Commons.Translations { id: words; directory: "file://${root}/i18n" }
    ScoreBug {
      id: bug
      strings: words
      kitFor: () => ({ logo: "", primary: "#CE1126", accent: "#FFFFFF" })
      game: Demo.game("live")
      readonly property bool up: home.scoring
      onUpChanged: root.say(up ? "from" : "until", Date.now())
    }
    // By then it has read Hyprland's own setting.
    Timer { interval: 1000; running: true; onTriggered: {
      Commons.Style.reduceMotion = ${isStill}
      bug.celebrateGoal("home", true, false)
    } }
    Timer { interval: 6000; running: true; onTriggered: Qt.quit() }`,
    { imports: ['"lib/Demo.js" as Demo'], onSaid: (name, value) => { said[name] = value } })
    assert.deepEqual(await shell.exited, [])
    return said.until - said.from
  }
  const [moving, still] = await Promise.all([goal(false), goal(true)])
  assert.ok(moving > 1500 && Math.abs(moving - still) < 400, `${moving} ms, and ${still} without`)
})
