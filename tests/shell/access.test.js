// The menu with the keyboard alone, and the scorebug with animations off.
const { test } = require("node:test"), assert = require("node:assert/strict")
const { root, load } = require("../load"), { run } = require("../quickshell")
const Spring = load("tests/spring.js"), { TEAMS } = load("data/Teams.js")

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
  property var keys: [Qt.Key_Right, Qt.Key_J, Qt.Key_L, Qt.Key_PageDown, Qt.Key_Home, Qt.Key_Tab, Qt.Key_Down]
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
    if (!root.keys.length) { root.say("day", new Date(calendar.day).getDate()); return Qt.quit() }
    fingers.keyClick(root.keys.shift())
    Qt.callLater(() => Qt.callLater(() => root.say("at", at())))
  } }`, {
    imports: ["QtTest", '"lib/Settings.js" as Settings'],
    onSaid: (name, value) => said.push([name, value])
  })
  assert.deepEqual(await shell.exited, [])
  assert.deepEqual(said, [["stop", 9], ["at", 10], ["at", 17], ["at", 18], ["at", 1], ["at", 9],
    ["at", 0], ["at", 0], ["day", 9]])
})

test("arrows get to any team and setting, and Shift moves a piece of the bar's line", { timeout: 20000 }, async () => {
  const said = []
  const shell = run(`
  Commons.Translations { id: words; directory: "file://${root}/i18n" }
  property var config: Settings.read({ teams: [], barLive: ["puck", "score", "clock"] })
  readonly property var feed: ({
    config: root.config, now: Date.now(), kit: () => ({ logo: "", primary: "#CE1126", accent: "#FFFFFF" }),
    records: {}, standings: [], results: [], nextGames: [], games: [], traffic: { log: [] }
  })
  FloatingWindow {
    implicitWidth: 900; implicitHeight: 1200
    Column {
      id: area
      Keys.onPressed: event => {
        event.accepted = Roam.go(area, { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1],
          [Qt.Key_Down]: [0, 1] }[event.key] ?? [0, 0])
      }
      TeamGrid {
        width: 800
        page: SettingsPage { visible: false; strings: words; feed: root.feed; name: "teams" }
        onClicked: abbrev => root.say("team", abbrev)
      }
      BrickBox {
        id: box
        width: 800; which: "barLive"; game: null
        about: ({ teams: [], now: 0, others: 0, table: [], last: null, strings: words, locale: "en_US" })
        page: SettingsPage {
          visible: false; strings: words; feed: root.feed; name: "bar"
          onChanged: values => {
            root.config = Object.assign({}, root.config, values)
            root.say("line", values.barLive)
          }
        }
      }
    }
    TestCase { id: fingers; when: false }
  }
  property var keys: [Qt.Key_Down, Qt.Key_Right, Qt.Key_Right, Qt.Key_Down, Qt.Key_Return, Qt.Key_Left, Qt.Key_Return,
    Qt.Key_Down, Qt.Key_Down, Qt.Key_Down, Qt.Key_Left, Qt.Key_Left]
  Timer { interval: 700; running: true; onTriggered: {
    area.forceActiveFocus()
    root.keys.forEach(key => fingers.keyClick(key))
    const { activeFocusItem: at } = area.Window
    root.say("on", at.brick ?? "")
    fingers.keyClick(Qt.Key_Left, Qt.ShiftModifier)     // nowhere to go
    fingers.keyClick(Qt.Key_Right, Qt.ShiftModifier)
    again.start()
  } }
  Timer { id: again; interval: 100; onTriggered: {
    fingers.keyClick(Qt.Key_Right, Qt.ShiftModifier)
    done.start()
  } }
  Timer { id: done; interval: 100; onTriggered: {
    fingers.keyClick(Qt.Key_Return)
    Qt.callLater(() => { root.say("on", area.Window.activeFocusItem.brick); Qt.quit() })
  } }`, {
    imports: ["QtTest", '"menu/controls"', '"menu/settings"', '"lib/Settings.js" as Settings', '"lib/Roam.js" as Roam'],
    onSaid: (name, value) => said.push([name, value])
  })
  assert.deepEqual(await shell.exited, [])
  const [first, second, ...rest] = said, metro = TEAMS.filter(team => team.division === "Metropolitan")
  assert.deepEqual([first, second], [["team", metro[2].abbrev], ["team", metro[1].abbrev]])
  assert.deepEqual(rest, [["on", "puck"], ["line", ["score", "puck", "clock"]],
    ["line", ["score", "clock", "puck"]], ["line", ["score", "clock"]], ["on", "clock"]])
})

test("a tile that was carried off still takes Return and Space", { timeout: 20000 }, async () => {
  const said = []
  const shell = run(`
  FloatingWindow {
    implicitWidth: 400; implicitHeight: 400
    DragTile {
      id: tile
      width: 100
      onTapped: root.say("tile", "tapped")
      onDropped: root.say("tile", "dropped")
    }
    // One whose line is built anew by the drop.
    Repeater {
      id: line
      model: 1
      DragTile {
        y: 300; width: 100
        onDropped: { root.say("tile", "gone"); line.model = 0 }
      }
    }
    TestCase { id: fingers; when: false }
  }
  function drag(x, y, tile) {
    fingers.mousePress(tile, 10, 10)
    fingers.mouseMove(tile, x, y)
    fingers.mouseRelease(tile, x, y)
  }
  Timer { interval: 700; running: true; onTriggered: {
    root.drag(60, 20, tile)     // let go on the tile itself
    root.drag(60, 200, tile)
    root.drag(60, 200, line.itemAt(0))
    keys.start()
  } }
  Timer { id: keys; interval: 100; onTriggered: {
    tile.forceActiveFocus()
    fingers.keyClick(Qt.Key_Return)
    fingers.keyClick(Qt.Key_Space)
    Qt.quit()
  } }`, { imports: ["QtTest", '"menu/controls"'], onSaid: (name, value) => said.push(value) })
  assert.deepEqual(await shell.exited, [])
  assert.deepEqual(said, ["dropped", "dropped", "gone", "tapped", "tapped"])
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

test("a player the pointer rests on is loaded ahead, and not who it passes over", { timeout: 20000 }, async () => {
  const hinted = []
  const shell = run(`
  Commons.Translations { id: words; directory: "file://${root}/i18n" }
  Traffic { id: line; protocols: "=file"; beat: 10000 }
  FloatingWindow {
    implicitWidth: 800; implicitHeight: 1500
    ScoreBug {
      id: bug
      readonly property var live: Demo.game("live")
      width: 760; clickable: true; mode: "game"
      strings: words; album: Album { cacheDir: ""; traffic: line }
      kitFor: () => ({ logo: "", primary: "#CE1126", accent: "#FFFFFF" })
      game: Object.assign({}, live, {
        events: live.events.map((event, i) => Object.assign({}, event, event.kind === "penalty" && { player: "p" + i }))
      })
      GamePanel { id: panel; bug: bug; shown: true; onHintedChanged: root.say("hinted", hinted) }
    }
    TestCase { id: hand; when: false }
  }
  function rows(item) { return (item.penalty ? [item] : []).concat(...Array.from(item.children, rows)) }
  property int step: 0
  Timer { interval: 600; running: true; repeat: true; onTriggered: {
    const [first, second, third] = root.rows(panel)
    if (step === 0) root.say("rows", [first, third].map(({ penalty }) => penalty.player))
    if (step === 0) [first, second, third].forEach(row => hand.mouseMove(row, 200, 10))
    if (step === 1) hand.mouseMove(first, 200, 10)
    if (step === 2) Qt.quit()
    step++
  } }`, {
    imports: ["QtTest", '"lib/Demo.js" as Demo', '"scorebug/panel"'],
    onSaid: (name, value) => hinted.push(value)
  })
  assert.deepEqual(await shell.exited, [])
  const [[first, third], ...asked] = hinted
  assert.notEqual(first, third)
  assert.deepEqual(asked, [third, first])
})
