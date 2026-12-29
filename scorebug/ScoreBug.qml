import QtQuick
import qs.Commons as Commons
import "../data/Game.js" as Game
import "../lib/Format.js" as Format
import "../lib/Skins.js" as Skins
import "../lib/Settings.js" as Settings
import "parts"

// The broadcast scorebug: a strip in one of the designs, with the tab, banners
// and lists they all share. It draws what it's given, a reading from Game.js or
// the next game from Schedule.js, and leaves every decision to its owner.
Item {
  id: root

  required property var strings
  required property var kitFor          // a team's logo and colors, see Feed.kit
  property string design: "barnburner"  // see Settings.DESIGNS
  property real unit: 1                 // at 1 the full strip is 52 pixels tall
  function px(n) { return Math.round(n * unit) }

  // ---- What it shows -------------------------------------------------------

  property string mode: "game"          // or "next", for the next game
  property var game: null
  property var nextGame: null
  property var records: ({})
  property real clockSeconds: 0
  property bool old: false              // nothing new for a while, see Game.isOld
  property bool lost: false             // the league can't be reached
  // What to say where there's nothing yet.
  readonly property string waiting: strings.t(lost ? "unreachable" : "panel.loading")
  property bool up: false               // on the screen to be watched, not coming or going
  property real penaltySeconds: -1      // left in a power play, or -1
  property real now: Date.now()
  property var board: []                // tonight's games, see Schedule.board
  property var details: null            // around the game, see Details.js
  property var videos: null             // see Videos.js
  property var almanac: null            // players and teams, see Almanac.qml
  property var album: null              // their pictures, see Album.qml
  property string ourSide: "home"       // the followed team, or the top one of two
  property bool listOpen: false
  property bool listAlert: false        // somebody scored in another game

  // ---- Where it is ---------------------------------------------------------

  // The most units a strip is ever wide, and room for it and its lists: to
  // either side of the strip, and in height.
  readonly property real widest: 680
  property real leftRoom: Infinity
  property real rightRoom: Infinity
  property real heightRoom: Infinity
  // Along the bottom of the screen the tab and lists open upward, out of the
  // top of this item. The strip is always at its origin.
  property bool low: false
  property bool arranging: false        // see ArrangeHandles
  property bool still: false            // a picture of itself: nothing to click
  property bool clickable: false
  property real volume: 1               // of the panel's videos, from one to the next
  property bool muted: false

  signal clicked()
  signal listClicked()
  signal picked(string id)
  signal arrangeToggled()
  // From anywhere on the panel, for a page of their own.
  signal playerAsked(string player)
  signal playerHinted(string player)    // the pointer is on them, or "" on nobody
  signal teamAsked(string side)
  signal resizeStarted()
  signal resized(real factor)           // against its size at the start
  signal resizeEnded()
  signal moveStarted()
  signal moved(real dx, real dy)        // since the start
  signal moveEnded()

  // For the window's click mask.
  readonly property Item stripItem: strip
  readonly property Item listItem: listArea

  // ---- For the parts and designs -------------------------------------------

  readonly property color dark: "#141414"
  readonly property color paper: "#F2F2F2"
  readonly property color ink: "#111111"
  readonly property color gold: Skins.GOLD
  readonly property color amber: "#F2A324"
  readonly property real lettering: 0.74    // pixels to a point of BugText

  readonly property TeamSide away: TeamSide { bug: root; side: "away" }
  readonly property TeamSide home: TeamSide { bug: root; side: "home" }
  readonly property bool hasList: board.length > 1
  readonly property bool listHovered: listMouse.containsMouse

  readonly property bool nextMode: mode === "next" && !!nextGame
  readonly property bool live: !nextMode && !!game && Game.isLive(game.state)
  readonly property bool ended: !nextMode && !!game && Game.isFinal(game.state)
  readonly property bool pregame: !nextMode && !!game && !live && !ended
  readonly property bool intermission: live && game.intermission
  // No clock then, and attempts instead of shots.
  readonly property bool shootout: live && game.periodType === "SO"
  readonly property var situation: live && !intermission ? game.situation : null

  readonly property string locale: Commons.I18n.formatLocale
  // .907, for a goalie's share of saves, and 1.000 for all of them.
  function saves(share) {
    const text = share < 0 ? "" : Commons.I18n.formatNumber(share, 3)
    return share < 0.9995 ? text.replace(/^.(?=\D)/, "") : text
  }
  // Miles and feet where the clock has its AM and PM to go with them.
  readonly property bool miles: Qt.locale(locale).measurementSystem !== Locale.MetricSystem
  readonly property string periodLabel: nextMode ? Format.date(nextGame.start, locale)
    : pregame ? strings.t("pregame")
    : shootout ? strings.t("shootout")
    : live ? Format.period(game, strings) : ""
  // For designs without room for the long one.
  readonly property string shortPeriod: shootout ? strings.t("period.so")
    : intermission ? strings.t("intermission").arg(periodLabel) : periodLabel
  readonly property string clockLabel: nextMode ? Format.timeOfDay(nextGame.start, locale)
    : pregame ? (game.start ? Format.timeOfDay(game.start, locale) : "")
    : ended ? Format.final(game, strings).toUpperCase()
    : live && !shootout ? Format.clock(clockSeconds) : ""

  // ---- The strip -----------------------------------------------------------

  Loader {
    id: strip
    x: Math.round((root.width - width) / 2)
    opacity: root.old ? 0.6 : 1
    function load() { setSource("designs/" + Settings.DESIGNS[root.design] + ".qml", { bug: root }) }
    Component.onCompleted: load()
    onLoaded: root.stopCelebrating()
  }
  onDesignChanged: strip.load()

  readonly property var shape: strip.item
  readonly property real stripH: strip.height

  SituationTab { id: tab; bug: root }

  // ---- Celebrations --------------------------------------------------------

  readonly property alias goalBanner: goalTiming
  readonly property alias winBanner: winTiming

  Celebration {
    id: goalTiming
    onStopped: root.nextHonor()
  }
  Celebration {
    id: winTiming
    enter: 300; beats: 3; beat: 420; swell: 1.08; beatEasing: Easing.InOutSine; hold: 6000; leave: 220
    onStopped: root.nextHonor()
  }
  Shine {
    id: shine
    x: root.stripItem.x; y: root.shape ? root.shape.bodyY : 0
    width: root.stripItem.width; height: root.shape ? root.shape.bodyH : 0
    beam: root.px(110)
  }

  // A win, or a player's round number: { side, words, detail, brief, won }.
  // detail goes under the words where there's room, and alone where there isn't. They wait for
  // a goal to have its moment, and for each other.
  property var honors: []
  property var honored: null            // the one that's up

  // big: one of ours. both: the other side scored too, between two readings.
  function celebrateGoal(side, big, both) {
    goalBanner.side = side
    goalBanner.beats = big ? 4 : 2
    goalBanner.hold = big ? 1400 : 500
    goalBanner.restart()
    if (big) shine.sweep()
    // Gold marks the latest goal.
    glow(side, 30000, both)
  }

  function celebrateWin(side, words) { honor({ side, words, detail: "", brief: strings.t("winBrief"), won: true }) }
  function celebrateMilestone(side, { who, kind, target }) {
    honor({
      side, won: false, brief: strings.t("feat.brief").arg(target),
      words: who.toUpperCase(), detail: strings.t("feat." + kind).arg(target)
    })
  }

  function honor(what) {
    honors = honors.concat([what])
    if (!goalBanner.running && !winBanner.running) nextHonor()
  }
  function nextHonor() {
    if (!honors.length || goalBanner.running) return
    honored = honors[0]
    honors = honors.slice(1)
    winBanner.side = honored.side
    winBanner.start()
    shine.sweep()
    if (honored.won) glow(honored.side, 90000, false)
  }

  function glow(side, ms, both) {
    if (!shape) return
    const scores = side === "home" ? [shape.homeScore, shape.awayScore] : [shape.awayScore, shape.homeScore]
    scores[0].startGlow(ms)
    if (both) scores[1].startGlow(ms)
    else scores[1].fadeGlow()
  }

  // Banners belong to the game they were for.
  readonly property string shownId: !nextMode && game ? game.id : ""
  onShownIdChanged: stopCelebrating()
  function stopCelebrating() {
    honors = []
    goalBanner.stop()
    winBanner.stop()
    shine.stop()
  }

  // ---- What opens under it --------------------------------------------------

  // Down to the end of the strip, or of the tab under it.
  readonly property real foot: Math.max(stripH, tab.reach)
  readonly property real panelGap: px(6)
  readonly property real openH: list.visible ? panelGap + list.height : 0

  implicitWidth: Math.max(strip.width, still ? 0 : list.width)
  implicitHeight: foot + openH

  // Centered under something as wide as the strip, but on the screen.
  function centeredX(w) {
    return Math.round(Math.max(strip.x - leftRoom,
      Math.min(strip.x + strip.width + rightRoom - w, strip.x + (strip.width - w) / 2)))
  }

  GamesList { id: list; bug: root; shown: root.listOpen && root.hasList }

  // Its share of the click mask.
  Item {
    id: listArea
    x: list.x; y: list.y
    width: list.shown ? list.width : 0
    height: list.shown ? list.height : 0
  }

  // ---- Clicks --------------------------------------------------------------

  // Over the whole strip, above the banners.
  Item {
    x: strip.x; width: strip.width; height: strip.height
    z: 1
    visible: !root.still

    MouseArea {
      anchors.fill: parent
      enabled: root.clickable
      cursorShape: Qt.PointingHandCursor
      onClicked: root.clicked()
    }
    MouseArea {
      id: listMouse
      anchors.right: parent.right
      width: root.shape ? root.shape.listButtonW : 0; height: parent.height
      visible: root.hasList
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.listClicked()
    }
    ArrangeHandles { bug: root; anchors.fill: parent; visible: root.arranging }
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.RightButton
      onClicked: root.arrangeToggled()
    }
  }
}
