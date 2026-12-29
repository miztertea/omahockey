import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import "../data/Teams.js" as Teams
import "../lib"
import "../lib/Settings.js" as Settings

// The window the scorebug floats in: which screen, where on it and how big, and
// moving and resizing it. As wide as the screen, short of a bar down the side,
// but only the scorebug itself takes clicks.
OverlayWindow {
  id: win

  required property var feed
  required property var director
  required property var strings
  config: feed.config
  // For the panel that opens under it.
  readonly property alias bug: scorebug
  readonly property point origin: Qt.point(center - stripW / 2 - scorebug.stripItem.x, top)
  signal changed(var values)            // settings to save

  screen: {
    const name = config.monitor || Hyprland.focusedMonitor?.name
    const screens = Array.from(Quickshell.screens)
    return screens.find(s => s.name === name) || screens[0] || null
  }
  // Until the scorebug has faded.
  shown: director.shown || scorebug.opacity > 0

  // Always from the top, so that taking the whole height to be arranged in never
  // moves the scorebug under a pointer that's holding still: its next click
  // would land where it was.
  anchors { top: true; left: true; right: true; bottom: director.arranging || resizing || low }
  implicitHeight: Math.ceil(gap
    + Math.max(scorebug.stripH + scorebug.px(30), scorebug.implicitHeight + scorebug.px(10)))

  // ---- Size ----------------------------------------------------------------

  readonly property real screenW: screen ? screen.width : 1920
  // Medium on this screen, following Omarchy's text size.
  readonly property real mediumUnit: Util.clamp(screenW / 3000, 0.8, 1.2) * Style.fontScale
  // A size picked on a big screen still has to fit a small one.
  readonly property real maxUnit: 0.96 * screenW / scorebug.widest
  readonly property real maxScale: Util.clamp(Math.floor(maxUnit / mediumUnit * 10) / 10, 1, 3)

  property real heldScale: 0            // while it's being resized
  property real startScale: 0
  readonly property bool resizing: heldScale > 0
  readonly property real unit: Math.min(maxUnit, mediumUnit * (heldScale || Settings.sizeFactor(config)))

  // The menu's sliders: seen on the scorebug as they move.
  property var triedX: null
  function previewPlace(x) {
    triedX = x
    director.preview(true)
  }
  function previewSize(scale) {
    heldScale = Settings.cleanScale(scale)
    director.preview(true)
  }
  function endPreview() {
    heldScale = 0
    triedX = null
    director.preview(false)
  }

  // ---- Place ---------------------------------------------------------------

  property bool moving: false
  property real heldCenter: -1          // while it's being moved or resized
  property real heldTop: 0
  property point start                  // the center and top when that began

  readonly property real gap: scorebug.px(10)
  readonly property real stripW: scorebug.stripItem.width
  // How far the center can go to either side.
  readonly property real reach: Math.max(0, width / 2 - stripW / 2 - gap)
  readonly property real wantedCenter: heldCenter >= 0 ? heldCenter : width / 2 + (triedX ?? config.x) * reach
  readonly property real center: Util.clamp(wantedCenter, width / 2 - reach, width / 2 + reach)

  readonly property real lowest: height - gap - scorebug.stripH
  readonly property bool low: moving ? heldTop + scorebug.stripH / 2 > height / 2 : config.edge === "bottom"
  readonly property real top: moving ? Util.clamp(heldTop, gap, lowest) : low ? lowest : gap
  readonly property real offset: Settings.cleanX(reach > 0 ? (center - width / 2) / reach : 0)

  function hold() {
    start = Qt.point(center, top)
    heldCenter = center
    heldTop = top
    director.dragging(true)
  }
  function letGo() {
    heldCenter = -1
    director.dragging(false)
  }

  // ---- Clicks --------------------------------------------------------------

  // Everything around the scorebug and its open list passes through to the
  // window underneath.
  mask: Region {
    id: clickable
    item: scorebug.stripItem
    Region { item: scorebug.listItem }
  }
  // It follows its items, but not what they're in.
  Connections {
    target: scorebug
    function onXChanged() { clickable.changed() }
    function onYChanged() { clickable.changed() }
  }

  // ---- Contents ------------------------------------------------------------

  // It has caught the middle of the screen.
  Rectangle {
    x: Math.round((parent.width - width) / 2)
    width: Math.max(1, scorebug.px(2)); height: parent.height
    color: scorebug.gold
    opacity: win.moving && win.heldCenter === win.width / 2 ? 0.7 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(100) } }
  }

  ScoreBug {
    id: scorebug

    strings: win.strings
    kitFor: win.feed.kit
    design: win.config.style
    unit: win.unit

    mode: win.director.mode
    game: win.director.game
    nextGame: win.director.nextGame
    // This season's, so not under a game of another.
    records: game && Number(game.id.slice(0, 4)) !== win.feed.playoffs?.year - 1 ? {} : win.feed.records
    clockSeconds: win.director.clock.seconds
    old: win.director.clock.old && !win.director.demoing
    lost: win.feed.traffic.lost
    up: win.director.shown
    penaltySeconds: win.director.clock.penaltySeconds
    now: win.director.clock.now
    board: win.director.board
    details: win.director.details
    videos: win.director.videos
    almanac: win.director.almanac
    album: win.feed.album
    ourSide: win.director.ourSide
    listOpen: win.director.listOpen
    listAlert: win.director.listAlert
    arranging: win.director.arranging
    clickable: win.director.trayAvailable && win.director.shown

    low: win.low
    leftRoom: win.center - win.stripW / 2 - win.gap
    rightRoom: win.width - win.center - win.stripW / 2 - win.gap
    heightRoom: win.screen ? win.screen.height * 0.92 : Infinity

    onClicked: win.director.toggleTray()
    onListClicked: win.director.toggleList()
    onPicked: id => win.director.select(id)
    onArrangeToggled: win.director.toggleArranging()

    onResizeStarted: {
      win.hold()
      win.startScale = win.unit / win.mediumUnit
      win.heldScale = win.startScale
    }
    onResized: factor => win.heldScale = Settings.cleanScale(win.startScale * factor)
    onResizeEnded: {
      const scale = Settings.cleanScale(win.unit / win.mediumUnit)
      if (win.heldScale !== win.startScale) win.changed({ size: "custom", scale, x: win.offset })
      win.heldScale = 0
      win.letGo()
    }

    onMoveStarted: { win.hold(); win.moving = true }
    onMoved: (dx, dy) => {
      // The middle of the screen holds on to it a little.
      const center = win.start.x + dx, middle = win.width / 2
      win.heldCenter = Math.abs(center - middle) < 36 * win.mediumUnit ? middle : center
      win.heldTop = win.start.y + dy
    }
    onMoveEnded: {
      win.changed({ x: win.offset, edge: win.low ? "bottom" : "top" })
      settling.restart()
      win.moving = false
      win.letGo()
    }

    x: Math.round(win.center - win.stripW / 2) - stripItem.x
    y: Math.round(restY + (win.low ? 1 : -1) * offstage * 14 * unit)

    // Let go of, it slides the rest of the way to its edge.
    property real restY: win.top
    Behavior on restY { enabled: settling.running; EaseOut { ms: 220 } }
    Timer { id: settling; interval: 300 }

    // In from its edge of the screen, and back out.
    property real offstage: win.director.shown ? 0 : 1
    opacity: win.director.shown ? 1 : 0
    scale: win.director.shown ? 1 : 0.97
    transformOrigin: win.low ? Item.Bottom : Item.Top
    readonly property int fade: win.director.shown ? 220 : 140
    Behavior on offstage { EaseOut { ms: scorebug.fade } }
    Behavior on scale { EaseOut { ms: scorebug.fade } }
    Behavior on opacity {
      NumberAnimation { duration: Style.duration(scorebug.fade - 10); easing.type: Easing.OutCubic }
    }
  }

  Connections {
    target: win.director
    function onCelebrateGoal(side, big, both) { scorebug.celebrateGoal(side, big, both) }
    function onCelebrateWin(side, abbrev) {
      scorebug.celebrateWin(side, win.strings.t("win").arg(Teams.nickname(abbrev).toUpperCase()))
    }
    function onCelebrateMilestone(side, feat) { scorebug.celebrateMilestone(side, feat) }
  }
}
