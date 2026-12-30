import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import "../data/Game.js" as Game
import "../data/Schedule.js" as Schedule
import "panel"

// The window of the panel about the game: under the scorebug, or wherever it
// has been dragged to.
OverlayWindow {
  id: win

  required property var director
  required property var dock            // the ScorebugWindow
  required property var radio           // the Tuner
  signal listened(string id, string side)
  signal changed(var values)            // settings to save
  signal rung(string id)                // a game's bell
  readonly property bool playing: panel.video !== ""

  screen: dock.screen
  // Not panel.visible, which is false for anything in a window that's hidden.
  shown: panel.opacity > 0
  onVisibleChanged: if (visible) Hyprland.refreshMonitors()

  // The whole screen for as long as it's open: Hyprland animates a window like
  // this to a new size, with what's in it stretched along the way.
  anchors { top: true; left: true; right: true; bottom: true }
  mask: Region { item: panel }

  // The screen, short of the bar.
  readonly property var reserved: Hyprland.monitorFor(screen)?.lastIpcObject.reserved ?? [0, 0, 0, 0]
  readonly property real areaW: (screen?.width ?? 1920) - reserved[0] - reserved[2]
  readonly property real areaH: (screen?.height ?? 1080) - reserved[1] - reserved[3]
  readonly property real gap: dock.gap

  // ---- Place ---------------------------------------------------------------

  // Under the scorebug. Once that's gone, where it was: a hidden window no
  // longer knows how wide the screen is.
  property point under
  Binding on under {
    when: win.director.shown
    value: Qt.point(win.dock.origin.x + panel.dockX, win.dock.origin.y)
    restoreMode: Binding.RestoreNone
  }

  Binding { target: win.director; property: "person"; value: panel.person }
  Binding { target: win.director; property: "club"; value: panel.club }
  Binding { target: win.director; property: "hinted"; value: panel.hinted }

  GamePanel {
    id: panel

    bug: win.dock.bug
    shown: win.director.panelShown
    pinned: win.director.pinned
    readonly property bool tuned: win.radio.game === win.director.game?.id
    radio: tuned && win.radio.on ? win.radio.side : ""
    radioTrouble: tuned ? win.radio.trouble : ""
    onRadioOpened: win.radio.openInBrowser()
    room: mover.docked ? dockRoom : win.areaH - 2 * (win.gap + pad)

    mover.home: Qt.point(win.under.x, win.under.y + dockY)
    mover.saved: win.config.panelAt
    mover.areaW: win.areaW
    mover.areaH: win.areaH
    mover.onPlaced: at => win.changed({ panelAt: at })
    x: mover.xIn(win.gap, win.gap)
    y: mover.yIn(win.gap, win.gap)

    // There's none to ring once it's over.
    bell: {
      const { subject, demoing } = win.director
      if (!subject || demoing || Game.isFinal(subject.state)) return ""
      return Schedule.hasBell(subject, win.config) ? "on" : "off"
    }
    onBellToggled: win.rung(win.director.subject.id)
    onPinToggled: win.director.pinned = !win.director.pinned
    onRadioToggled: side => win.listened(win.director.game.id, side)
    onClosed: win.director.trayOpen = false
  }
}
