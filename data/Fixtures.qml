import QtQuick
import Quickshell.Io
import "Schedule.js" as Schedule
import "Season.js" as Season

// The league's schedule: what's near for the lists, and the rest of the season
// for the calendar, a week at a time. It's kept on disk, see Season.js.
Item {
  id: root

  required property string api
  required property string cacheDir
  required property string protocols

  property var known: Season.NOTHING
  readonly property var games: known.games
  readonly property string end: known.end
  // The league's own day, which goes on past midnight.
  property string today: ""
  // Somebody is looking at these days: [from, until].
  property var span: null
  signal ready()                        // to be asked
  signal arrived()                      // some of it
  signal settled()                      // all that's near is here

  function knows(day) { return !!known.ages[day] || end !== "" && day >= end }

  // ---- Fetching ------------------------------------------------------------

  property bool isRead: false           // from the disk
  property real nowDue: 0
  property real nextDue: 0
  property int failures: 0

  function fetchNow() { ask("") }
  function ask(day) {
    if (!isRead || fetch.running) return
    fetch.day = day
    fetch.get(api + "schedule/" + (day || "now"))
  }

  // What's most needed, if anything is. Idle, there's time for the rest of the
  // season: a page each time.
  function step(isIdle) {
    const now = Date.now()
    if (now < nextDue) return
    if (now >= nowDue) { fetchNow(); return }
    if (!today) return
    const day = Season.dueNear(known, today, now)
      || (span ? Season.due(known, today, span[0], span[1], now) : "")
      || (isIdle ? Season.dueAnywhere(known, today, now) : "")
    if (day) ask(day)
  }
  function reach(from, until) {
    span = [from, until]
    step(false)
  }

  Fetch {
    id: fetch
    property string day: ""             // "" for now
    protocols: root.protocols
    onDone: output => {
      const page = Schedule.parseWeek(output), now = Date.now()
      if (!page) {
        // A minute, two, four, up to half an hour; early, to catch that beat.
        root.nextDue = now + Math.min(30, Math.pow(2, root.failures)) * 60000 - 5000
        root.failures = Math.min(root.failures + 1, 8)
        return
      }
      root.failures = 0
      if (!day) {
        root.today = page.from || new Date(now).toISOString().slice(0, 10)
        root.nowDue = now + 30 * 60000
      }
      root.known = Season.withPage(root.known, day || root.today, page, root.today, now)
      root.arrived()
      saveTimer.restart()
      if (!Season.dueNear(root.known, root.today, now)) root.settled()
      root.step(false)
    }
  }

  // ---- On disk -------------------------------------------------------------

  // The games near, from the other file: they have their channels.
  property var saved: []

  FileView {
    id: file
    path: root.cacheDir + "/season.json"
    printErrors: false
    onLoaded: if (!root.isRead) root.begin(Season.read(text(), Date.now()))
    onLoadFailed: if (!root.isRead) root.begin(Season.NOTHING)
  }
  function begin(kept) {
    known = Object.assign({}, kept, { games: Schedule.join([kept.games, saved], Season.MAX_GAMES) })
    isRead = true
    ready()
  }

  // Once a run of pages is in.
  Timer { id: saveTimer; interval: 5000; onTriggered: file.setText(Season.write(root.known)) }
}
