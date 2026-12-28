import QtQuick
import qs.Commons as Commons
import "../.."
import "../../data/Schedule.js" as Schedule
import "../../lib/Bricks.js" as Bricks
import "../../lib/Demo.js" as Demo
import "../../lib/Settings.js" as Settings
import "../../menu"
import "../../menu/settings"

// The schedule and the settings, side by side.
Sheet {
  id: sheet

  readonly property real evening: Date.parse("2026-12-26T19:00:00")
  readonly property QtObject storage: QtObject {
    property var used: ({ pictures: 21400000, logos: 4300000, league: 29000, free: 412e9 })
    property string cacheDir: ""
    signal cleared()
    function tidy() {}
  }
  readonly property var webhooks: [
    { id: "chat", service: "discord", on: true, address: "https://discord.com/api/webhooks/1/a" },
    { id: "lights", service: "homeAssistant", on: true, address: "http://homeassistant.local:8123/api/webhook/a" }
  ]
  readonly property var feed: ({
    storage, traffic: { log: [
      ["live", 180, 1.1e6], ["stats", 24, 4.2e5], ["videos", 6, 1.6e5], ["schedule", 2, 9e4], ["standings", 1, 3e4],
      ["pages", 5, 2.1e5], ["pictures", 31, 6.4e5]
    ].map(([kind, requests, bytes]) => ({ at: Date.now() - 3500000, kind, requests, bytes })) },
    config: Settings.read({ teams: ["CAR", "BOS"], notifications: true, webhooks,
      size: "custom", scale: 1.2, logos: era,
      hotkeys: { scorebug: "SUPER + SHIFT + H", radio: "SUPER + SHIFT + M" } }),
    kit: kitFor, lineOf: game => Schedule.line(game), whyEmpty: (isKnown, none) => none, now: evening, current: null,
    records: { TOR: "12-21-6", CAR: "27-6-3" },
    standings: [["TOR", 8, "1-6-3"], ["CAR", 1, "7-3-0"]].map(([abbrev, rank, lastTen]) => ({ abbrev, rank, lastTen })),
    others: ({}), readings: ({}), games: [], following: true,
    season: { games: [], end: "", knows: () => true, reach: () => {} },
    nextGames: [
      [1, "PIT", "CAR"], [2, "NYI", "BOS"], [2, "CAR", "NYR"], [5, "BOS", "TOR"]
    ].map(([days, away, home], i) => madeUp(i, days, away, home, { state: "FUT", tbd: i === 3 })),
    results: [["OTT", "CAR", 2, 5, ""], ["BOS", "NYR", 3, 4, "SO"], ["CAR", "NJD", 1, 3, ""]].map(
      ([away, home, awayScore, homeScore, extra], i) =>
        madeUp(10 + i, -1 - i, away, home, { state: "OFF", awayScore, homeScore, extra })),
    leagueGames: [["VGK", "SEA"], ["DAL", "STL"], ["EDM", "CGY"]].map(
      ([away, home], i) => madeUp(20 + i, 0.1, away, home, { state: "FUT" }))
  })

  function madeUp(i, days, away, home, more) {
    return Object.assign({
      id: String(2026020700 + i), away, home, start: evening + days * 24 * 3600000, tbd: false, extra: "",
      awayScore: 0, homeScore: 0, arena: "Lenovo Center", tv: [{ network: "FDSNSO", country: "US" }]
    }, more)
  }

  name: "Pages"
  color: Commons.Color.popups.background
  columns: 3; columnSpacing: 50; rowSpacing: 50
  Notifier {
    id: words
    strings: sheet.strings; config: sheet.feed.config
    kitFor: sheet.kitFor; isFavorite: () => true
  }

  ScheduleTab {
    width: 1000
    strings: sheet.strings; feed: sheet.feed
    board: Demo.board(Demo.game("live"), sheet.evening)
    shownId: "2099020001"
  }
  ScorebugTab {
    width: 815
    strings: sheet.strings; feed: sheet.feed
  }
  ScorebugTab {
    width: 815
    strings: sheet.strings
    feed: Object.assign({}, sheet.feed, {
      config: Settings.read({ teams: ["CAR", "BOS"], show: "moments", edge: "bottom", style: "topshelf", x: 0.4,
        upFor: 30 })
    })
  }
  TeamsTab {
    width: 815
    dressing: "CAR"
    strings: sheet.strings; feed: sheet.feed
  }
  NotificationsTab {
    words: words
    hooks: ({ answers: { chat: 204 } })
    width: 815
    strings: sheet.strings; feed: sheet.feed
  }
  AboutTab {
    width: 815
    strings: sheet.strings; feed: sheet.feed
  }
  GeneralTab {
    width: 815
    taken: ({ "SUPER + SHIFT + M": "Music", "SUPER + SHIFT + G": "Signal" })
    asking: ({ action: "games", keys: "SUPER + SHIFT + G" })
    strings: sheet.strings; feed: sheet.feed
  }
  BarTab {
    width: 815
    strings: sheet.strings; feed: sheet.feed
    section: "centerEnd"
  }
  BarTab {
    width: 815
    strings: sheet.strings
    feed: Object.assign({}, sheet.feed, {
      config: Object.assign({}, sheet.feed.config, { barLive: Bricks.READY.barLive[0] })
    })
    section: "right"
    live: true
  }
  BarTab {
    width: 815
    strings: sheet.strings; feed: sheet.feed
    section: "left"
    vertical: true
  }
}
