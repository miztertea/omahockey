import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "data/Game.js" as Game
import "data/Schedule.js" as Schedule
import "data/Teams.js" as Teams
import "lib"
import "lib/BarLine.js" as BarLine
import "lib/Settings.js" as Settings
import "menu"

// The icon in the bar, with the score or the next game beside it. Left click
// shows or hides the scorebug, right click opens the menu.
BarWidget {
  id: root
  moduleName: "miztertea.omahockey"

  readonly property var service: bar?.shell?.serviceFor(moduleName) ?? null
  readonly property var feed: service?.feed ?? null
  readonly property var director: service?.director ?? null
  readonly property var teams: feed?.config.teams ?? []
  readonly property bool following: feed?.following ?? false
  readonly property bool acceptsUnderFullscreen: true

  // Both can be set by `omarchy agent look plugin --set`, for a look.
  property string previewText: ""
  property bool onAir: service?.onAir ?? false

  implicitWidth: line.implicitWidth
  implicitHeight: line.implicitHeight

  Translations { id: catalog; directory: Qt.resolvedUrl("i18n") }

  // The settings live in this widget's entry in shell.json; the service has none
  // of its own. Later, so that the bar has put them in: a new widget starts out
  // without any.
  function pushSettings() { if (service) service.settings = settings }
  onSettingsChanged: Qt.callLater(pushSettings)
  onServiceChanged: Qt.callLater(pushSettings)

  // ---- Menu ----------------------------------------------------------------

  property bool popupOpen: false

  // open, close and opened are also how `omarchy-shell shell summon` works it.
  readonly property bool opened: popupOpen
  function open(tab = "") {
    if (!menu.item) return
    menu.item.goTo(tab)
    hook.settle()
    popupOpen = true
  }
  function close() { popupOpen = false }

  // Pinned, the menu stays up next to the apps and the bar's other panels.
  property bool pinned: false
  onPopupOpenChanged: if (!popupOpen) pinned = false
  onPinnedChanged: {
    if (pinned) bar.releasePopout(root)
    else if (popupOpen) bar.requestPopout(root)
  }

  // Another panel in the bar is opening, and its card takes over from this one.
  property bool popoutSwitchClosing: false
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    popupOpen = false
    Qt.callLater(() => { popoutSwitchClosing = false })
  }

  // The part of the bar it's in, and moving it to another, on the side of it
  // toward the center.
  readonly property string section: Settings.BAR_SECTIONS.find(name =>
    (bar?.layoutConfig?.[name] ?? []).some(entry => (entry.id ?? entry) === moduleName)) ?? ""
  function moveTo(name) {
    const place = name === "centerEnd" || name === "right" ? ["--index", "0"] : []
    Quickshell.execDetached(["omarchy", "bar", "move", moduleName, "--section", name].concat(place))
  }

  // What the menu hangs from: the widget's place when it opened, or was moved.
  // From the widget itself the menu would slip out from under the mouse whenever
  // the text beside the icon got longer or shorter. It stays a child of the
  // widget: in the window's own item it crashed the shell when a display went.
  Item {
    id: hook
    property point place
    function follow() {
      place = root.mapToItem(null, 0, 0)
      width = root.width; height = root.height
      hold()
    }
    function hold() {
      const at = root.mapToItem(null, 0, 0)
      x = place.x - at.x; y = place.y - at.y
    }
    // The bar takes a moment to lay itself out.
    function settle() { follow(); settling.restart() }
  }
  TransformWatcher {
    a: root.QsWindow.window?.contentItem ?? null; b: root
    onTransformChanged: settling.running ? hook.follow() : hook.hold()
  }
  Timer { id: settling; interval: 500 }
  onSectionChanged: hook.settle()

  Connections {
    target: root.service
    function onMenuRequested(screen, tab) {
      const here = root.QsWindow.window?.screen?.name
      if (here && screen && here !== screen) return
      // Again for the same page closes it.
      if (root.popupOpen && [menu.item.page, ""].includes(tab)) root.close()
      else root.open(tab)
    }
  }

  Loader {
    id: menu
    active: root.service !== null
    sourceComponent: Menu {
      service: root.service
      strings: catalog
      anchorItem: hook
      bar: root.bar
      owner: root
      open: root.popupOpen
      section: root.section
      pinned: root.pinned
      onPinToggled: root.pinned = !root.pinned
      onDismissed: if (!root.pinned) root.close()
      onCloseAsked: root.close()
      onMoved: section => root.moveTo(section)
    }
  }

  // ---- Text ----------------------------------------------------------------

  // On a small screen with large text the whole line would run into the widgets
  // on the right.
  readonly property bool tight: !!QsWindow.window && QsWindow.window.width / Style.fontScale < 1100
  readonly property string fullLine: describe(BarLine.FULL)
  // A bar down the side has room for the icon only.
  readonly property string shownLine: {
    if (vertical) return ""
    if (previewText !== "") return previewText
    if (!feed) return ""
    return describe(tight ? BarLine.brief(feed.config) : feed.config)
  }

  // Counts down with the scorebug, between readings of the game's clock.
  property real now: Date.now()
  Timer {
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: (root.director?.board ?? []).some(game => game.running)
    onTriggered: root.now = Date.now()
  }

  // What there is to tell about: a game on the board, if one is on or just over.
  readonly property var playing: (director?.board ?? []).filter(g => Game.isLive(g.state) || g.state === "PRE")
  readonly property var tonight: {
    if (!director || !feed) return null
    const id = director.demoing && director.game ? director.game.id : feed.currentId
    // Last night's score gives way to a game later today.
    return playing.find(g => g.id === id) ?? playing[0]
      ?? director.board.find(g => Schedule.isRecent(g, feed.now)) ?? null
  }
  // Or else the next one.
  readonly property var next: feed?.nextGames[0] ?? null

  function describe(settings) {
    if (!director || !feed) return ""
    if (!following && !director.demoing) return catalog.t("pickTeams")
    const config = Object.assign({}, settings, { teams })
    if (tonight) {
      const shown = Object.assign({}, tonight, { seconds: Game.secondsLeft(tonight, now) })
      return BarLine.join(BarLine.live(shown, config, playing.includes(tonight) ? playing.length - 1 : 0, catalog))
    }
    return next ? BarLine.join(BarLine.next(next, config, feed.now, catalog, Commons.I18n.formatLocale)) : ""
  }

  readonly property string logoTeam: {
    if (!following) return ""
    const soon = !!next && director.board.some(g => g.id === next.id)
    // With no words beside it there's nobody to mix up.
    const config = vertical ? Object.assign({}, feed.config, { barNextTeams: "both" }) : feed.config
    return BarLine.logoTeam(config, tonight ?? (next && BarLine.sides(next)), !!tonight || soon)
  }

  // With neither there would be nothing to click.
  readonly property string icon: {
    const picked = following ? feed.config.barIcon : "puck"
    return picked === "none" && !shownLine || picked === "logo" && !logoTeam ? "puck" : picked
  }

  Row {
    id: line
    Part {
      text: Settings.BAR_ICONS[root.icon]
      hasVisualContent: root.icon !== "none"
      fixedWidth: root.vertical ? -1 : Style.bar.iconSlot
      fixedHeight: root.vertical ? Style.bar.iconSlot : -1
      Logo {
        anchors.centerIn: parent
        width: Style.space(24); height: width
        visible: root.icon === "logo"
        source: visible ? root.feed.kit(root.logoTeam).logo : ""
      }
      RadioWaves {
        anchors.centerIn: parent
        width: Math.min(parent.width, parent.height) + Style.space(2); height: width
        on: root.onAir
        // Dark on a light bar, to stand out on either.
        color: Teams.luminance(Commons.Color.bar.text) > 0.4 ? "#2FD673" : "#0B7A3B"
      }
    }
    Part { text: root.shownLine }
  }

  component Part: WidgetButton {
    bar: root.bar
    // What was left out is in the tooltip.
    tooltipText: (root.fullLine !== root.shownLine && root.fullLine ? root.fullLine + "\n" : "")
      + (root.onAir ? catalog.t("radio.team").arg(root.service?.radio.team ?? "") + "\n" : "")
      + catalog.t(root.following ? "tooltip" : "tooltipEmpty")
    active: !!root.director && root.director.goalFlash
    onPressed: mouseButton => {
      if (root.popupOpen && (!root.pinned || mouseButton === Qt.RightButton)) root.close()
      else if (mouseButton === Qt.RightButton || !root.following) root.open()
      else if (root.director.toggle() === "nothing to show") root.open()
    }
  }
}
