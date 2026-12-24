import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model
import "League.js" as League
import "Demo.js" as Demo

// The plugin's long-lived half: the feed, the director, and the scorebug's
// window. The bar widget hands it the settings.
Item {
  id: root

  property var shell: null
  property alias settings: league.settings
  readonly property alias feed: league
  readonly property alias director: conductor

  Commons.Translations { id: catalog; directory: Qt.resolvedUrl("i18n") }

  Feed { id: league }

  Director {
    id: conductor
    feed: league
    onBugShownChanged: if (bugShown) win.up = true
    onCelebrate: function(side, big, both) { scorebug.celebrate(side, big, both) }
    onCelebrateWin: function(side, abbrev) {
      scorebug.winText = catalog.t("win").arg(League.nickname(abbrev).toUpperCase())
      scorebug.celebrateWin(side)
    }
    onNotice: function(kind, game, side) { root.notify(kind, game, side) }
  }

  // Under our own name, so do not disturb and the rest of Omarchy's
  // notification settings apply. A click brings the game up.
  function notify(kind, g, side) {
    var away = g.away.abbrev || g.away, home = g.home.abbrev || g.home
    var title, body, face = ""
    if (kind === "soon" || kind === "start") {
      title = catalog.t("matchup").arg(League.nickname(away)).arg(League.nickname(home))
      body = kind === "start" ? catalog.t("notify.startBody") : catalog.t("notify.soonBody")
        .arg(League.plainSpaces(new Date(g.start).toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), Locale.ShortFormat)))
      face = [away, home].filter(conductor.isFavorite)[0] || home
    } else {
      face = g[side].abbrev
      title = catalog.t(kind === "final" ? "notify.finalTitle" : kind === "goal" ? "notify.goalTitle" : "notify.againstTitle")
        .arg(League.nickname(face))
      var score = League.scoreLine(g), period = League.periodName(g, catalog)
      var who = League.lastScorer(g, side)
      body = kind === "final" ? (g.periodType === "REG" ? catalog.t("final") : catalog.t("finalExtra").arg(period)) + " · " + score
        : (who ? who + " · " : "") + score + " · " + period + " " + Model.mmss(g.seconds)
    }
    var logo = league.logo(face)
    var argv = ["omarchy-notification-send", "--app-name", "OmaHockey", League.noMarkup(title), League.noMarkup(body)]
    if (/^file:/.test(logo)) argv.push("--image", decodeURI(logo.replace("file://", "")))
    Quickshell.execDetached(argv.concat(["--exec", "omarchy-shell", "-q", "omahockey", "show", String(g.id)]))
  }

  // The size slider: seen on the scorebug as it moves, saved when let go.
  readonly property real maxScale: Math.max(1, Math.min(3, Math.floor(win.maxUnit / win.mediumUnit * 10) / 10))
  function previewSize(scale) {
    win.dragUnit = Math.min(win.maxUnit, win.mediumUnit * League.cleanScale(scale))
    conductor.preview(true)
  }
  function endPreview() {
    win.dragUnit = 0
    conductor.preview(false)
  }

  function saveSettings(values) {
    var entry = {}
    for (var k in settings) entry[k] = settings[k]
    for (k in values) entry[k] = values[k]
    // Here first, so nothing jumps while the file is written.
    settings = entry
    if (shell && typeof shell.updateEntryInline === "function") shell.updateEntryInline("miztertea.omahockey", entry)
  }

  // For the bar widget on the focused screen.
  // The bracket shows last spring's, to see a full one.
  property bool playoffsDemo: false
  signal cardRequested(string screen, string tab)

  ShellIpc {
    target: "omahockey"
    function toggle(): string { return conductor.toggle() }
    function tray(): string { return conductor.toggleTray() }
    function list(): string { return conductor.toggleList() }
    function select(id: string): string { return conductor.select(id) ? "ok" : "not on now" }
    function resize(): string { return conductor.toggleSizing() }
    function card(tab: string): string {
      root.cardRequested(Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "", tab)
      return "ok"
    }
    function show(id: string): string { return conductor.show(id) }
    // What each notification looks like, whatever the settings.
    function notify(kind: string): string {
      if (!/^(soon|start|goal|against|final)$/.test(kind)) return "one of: soon start goal against final"
      var g = Demo.game(kind === "final" ? "won" : "live")
      if (kind === "soon") g.start = Date.now() + 15 * 60000
      root.notify(kind, g, kind === "against" ? "away" : kind === "soon" || kind === "start" ? "" : "home")
      return "ok"
    }
    function refresh(): string { league.refresh(); return "ok" }
    function demo(name: string): string {
      root.playoffsDemo = name === "playoffs"
      if (!root.playoffsDemo) return conductor.demo(name)
      return card("playoffs")
    }
    function state(): string {
      return JSON.stringify({ shown: conductor.bugShown, teams: league.config.teams, favorites: league.config.favorites,
        game: conductor.live, board: conductor.board, next: conductor.nextGame })
    }
  }

  PanelWindow {
    id: win
    // Stays up until the scorebug has faded.
    property bool up: false
    // While its size is being changed: the unit when that began, and now.
    property real dragFrom: 0
    property real dragUnit: 0
    // Being arranged, it has the whole screen to move in; clicks still only
    // land on the scorebug.
    readonly property bool arranging: conductor.sizing || dragUnit > 0

    // Where the strip is: its middle, and its top. The window is as wide as
    // the screen (short of a bar down the side), so all of this is inside it.
    property bool moving: false
    property real heldCenter: -1          // while moving or resizing
    property real heldTop: 0
    readonly property bool low: moving ? heldTop + scorebug.h / 2 > height / 2 : league.config.edge === "bottom"
    readonly property real gap: Math.round(10 * scorebug.unit)
    readonly property real stripW: scorebug.stripItem.width
    // How far the middle can go to either side.
    readonly property real reach: Math.max(0, width / 2 - stripW / 2 - gap)
    readonly property real center: Math.max(width / 2 - reach, Math.min(width / 2 + reach,
      heldCenter >= 0 ? heldCenter : width / 2 + league.config.x * reach))
    readonly property real stripTop: moving ? Math.max(gap, Math.min(height - gap - scorebug.h, heldTop))
      : low ? height - gap - scorebug.h : gap
    function xNow() { return reach > 0 ? League.cleanX((center - width / 2) / reach) : 0 }
    property real grabCenter: 0
    property real grabTop: 0
    readonly property bool centered: moving && heldCenter === width / 2

    readonly property real room: screen ? screen.width : 1920
    // Medium on this screen, following Omarchy's text size.
    readonly property real mediumUnit: Math.max(0.8, Math.min(1.2, room / 3000)) * Style.fontScale
    // As wide as the screen allows.
    readonly property real maxUnit: 0.96 * room / scorebug.widest
    screen: {
      var want = league.config.monitor || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")
      var list = Quickshell.screens
      for (var i = 0; i < list.length; i++) if (list[i].name === want) return list[i]
      return list.length ? list[0] : null
    }
    visible: up
    color: "transparent"
    anchors.left: true
    anchors.right: true
    // Always from the top, so a resize never moves things under a pointer
    // that's holding still: its next click would land where they were.
    anchors.top: true
    anchors.bottom: arranging || low
    exclusionMode: ExclusionMode.Normal
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omahockey"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // Only the scorebug and its open panel take clicks: everything else
    // around it passes through to the window underneath.
    mask: Region {
      id: hitRegion
      item: scorebug.stripItem
      Region { item: scorebug.trayHitItem }
    }
    // The strip slides and changes width, the panels open and close: keep
    // the click region in step with them.
    Connections {
      target: scorebug
      function onXChanged() { hitRegion.changed() }
      function onYChanged() { hitRegion.changed() }
    }
    Connections {
      target: scorebug.stripItem
      function onXChanged() { hitRegion.changed() }
      function onYChanged() { hitRegion.changed() }
      function onHeightChanged() { hitRegion.changed() }
      function onWidthChanged() { hitRegion.changed() }
    }
    Connections {
      target: scorebug.trayHitItem
      function onXChanged() { hitRegion.changed() }
      function onWidthChanged() { hitRegion.changed() }
      function onHeightChanged() { hitRegion.changed() }
      function onYChanged() { hitRegion.changed() }
    }

    implicitHeight: Math.ceil(gap + Math.max(scorebug.h + 30 * scorebug.unit, scorebug.implicitHeight + 10 * scorebug.unit))

    // It has caught the middle of the screen.
    Rectangle {
      x: Math.round((win.width - width) / 2); height: win.height
      width: Math.max(1, Math.round(2 * scorebug.unit))
      color: scorebug.gold
      opacity: win.centered ? 0.7 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(100) } }
    }

    ScoreBug {
      id: scorebug
      strings: catalog
      // A size picked on a big screen still has to fit a small one.
      unit: win.dragUnit > 0 ? win.dragUnit : Math.min(win.maxUnit, win.mediumUnit * League.sizeFactor(league.config))
      room: win.screen ? win.screen.height * 0.92 : 100000
      look: league.config.style
      sizing: conductor.sizing
      onResizeBegan: { win.heldCenter = win.center; win.dragFrom = unit; win.dragUnit = unit; conductor.sizingBusy(true) }
      onSizingToggled: conductor.toggleSizing()
      onResized: function(factor) {
        win.dragUnit = Math.min(win.maxUnit, win.mediumUnit * League.cleanScale(win.dragFrom * factor / win.mediumUnit))
      }
      onResizeEnded: {
        if (win.dragUnit !== win.dragFrom)
          root.saveSettings({ size: "custom", scale: League.cleanScale(win.dragUnit / win.mediumUnit), x: win.xNow() })
        win.dragUnit = 0
        win.heldCenter = -1
        conductor.sizingBusy(false)
      }
      low: win.low
      leftRoom: win.center - win.stripW / 2 - win.gap
      rightRoom: win.width - win.center - win.stripW / 2 - win.gap
      onMoveBegan: {
        win.grabCenter = win.center; win.grabTop = win.stripTop
        win.heldCenter = win.grabCenter; win.heldTop = win.grabTop
        win.moving = true
        conductor.sizingBusy(true)
      }
      onMoved: function(dx, dy) {
        var c = win.grabCenter + dx
        // The middle of the screen holds on to it a little.
        win.heldCenter = Math.abs(c - win.width / 2) < 36 * win.mediumUnit ? win.width / 2 : c
        win.heldTop = win.grabTop + dy
      }
      onMoveEnded: {
        root.saveSettings({ x: win.xNow(), edge: win.low ? "bottom" : "top" })
        settling.restart()
        win.moving = false
        win.heldCenter = -1
        conductor.sizingBusy(false)
      }
      game: conductor.live
      records: league.records
      nextGame: conductor.nextGame
      mode: conductor.bugMode
      logoFor: function(abbrev) { return league.logo(abbrev) }
      trayOpen: conductor.trayOpen
      clickable: conductor.trayAvailable && conductor.bugShown
      onClicked: conductor.toggleTray()
      board: conductor.board
      listOpen: conductor.listOpen
      listAlert: conductor.listAlert
      now: conductor.tickNow
      onListClicked: conductor.toggleList()
      onPicked: function(id) { conductor.select(id) }
      clockSeconds: conductor.clockSeconds
      ppSeconds: conductor.ppSeconds
      x: Math.round(win.center - win.stripW / 2) - stripItem.x
      // Let go of, it slides the rest of the way to its edge.
      property real restY: win.stripTop
      Behavior on restY {
        enabled: settling.running
        NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
      Timer { id: settling; interval: 300 }
      // In from its edge of the screen, and back out.
      property real away: conductor.bugShown ? 0 : 1
      y: Math.round(restY - stripItem.y + (win.low ? 1 : -1) * away * 14 * unit)
      opacity: conductor.bugShown ? 1 : 0
      scale: conductor.bugShown ? 1 : 0.97
      transformOrigin: win.low ? Item.Bottom : Item.Top

      Behavior on away {
        NumberAnimation { duration: Style.duration(conductor.bugShown ? 220 : 140); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
      Behavior on scale {
        NumberAnimation { duration: Style.duration(conductor.bugShown ? 220 : 140); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
      Behavior on opacity {
        NumberAnimation { duration: Style.duration(conductor.bugShown ? 200 : 130); easing.type: Easing.OutCubic }
      }
      onOpacityChanged: if (opacity === 0 && !conductor.bugShown) win.up = false
    }
  }
}
