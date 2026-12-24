import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import "League.js" as League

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
  }

  // For the bar widget on the focused screen.
  signal cardRequested(string screen, string tab)

  ShellIpc {
    target: "omahockey"
    function toggle(): string { return conductor.toggle() }
    function tray(): string { return conductor.toggleTray() }
    function list(): string { return conductor.toggleList() }
    function select(id: string): string { return conductor.select(id) ? "ok" : "not on now" }
    function card(tab: string): string {
      root.cardRequested(Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "", tab)
      return "ok"
    }
    function refresh(): string { league.refresh(); return "ok" }
    function demo(name: string): string { return conductor.demo(name) }
    function state(): string {
      return JSON.stringify({ shown: conductor.bugShown, teams: league.config.teams, favorites: league.config.favorites,
        game: conductor.live, board: conductor.board, next: conductor.nextGame })
    }
  }

  PanelWindow {
    id: win
    // Stays up until the scorebug has faded.
    property bool up: false
    screen: {
      var want = league.config.monitor || (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")
      var list = Quickshell.screens
      for (var i = 0; i < list.length; i++) if (list[i].name === want) return list[i]
      return list.length ? list[0] : null
    }
    visible: up
    color: "transparent"
    anchors.top: true
    margins.top: Math.round(10 * scorebug.unit)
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
      function onYChanged() { hitRegion.changed() }
    }
    Connections {
      target: scorebug.stripItem
      function onWidthChanged() { hitRegion.changed() }
    }
    Connections {
      target: scorebug.trayHitItem
      function onWidthChanged() { hitRegion.changed() }
      function onHeightChanged() { hitRegion.changed() }
      function onYChanged() { hitRegion.changed() }
    }

    implicitWidth: Math.ceil(scorebug.implicitWidth) + 2
    implicitHeight: Math.ceil(Math.max(scorebug.h + 30 * scorebug.unit, scorebug.implicitHeight + 10 * scorebug.unit))

    ScoreBug {
      id: scorebug
      strings: catalog
      unit: {
        var w = win.screen ? win.screen.width : 1920
        var size = { small: 0.85, medium: 1, large: 1.25 }[league.config.size]
        return size * Math.max(0.8, Math.min(1.2, w / 3000))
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
      x: 1
      y: conductor.bugShown ? 0 : -Math.round(14 * unit)
      opacity: conductor.bugShown ? 1 : 0
      scale: conductor.bugShown ? 1 : 0.97
      transformOrigin: Item.Top

      Behavior on y {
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
