import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "data/Game.js" as Game
import "data/Teams.js" as Teams
import "lib"
import "lib/BarLine.js" as BarLine
import "lib/Bricks.js" as Bricks
import "lib/Settings.js" as Settings
import "menu"
import "menu/controls"

// The line in the bar about the game that's on, or the next one, as it's put
// together in the settings. Left click shows or hides the scorebug, right click
// opens the menu.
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

  // Counts down with the scorebug, between readings of the game's clock.
  readonly property real now: ticks.date.getTime()
  SystemClock { id: ticks; enabled: (root.director?.board ?? []).some(game => Game.isLive(game.state)) }

  // What there is to tell about: a game on the board, if one is on, or over for
  // no longer than the settings say.
  readonly property var playing: (director?.board ?? []).filter(g => Game.isLive(g.state) || g.state === "PRE")
  readonly property var tonight: {
    if (!director || !feed) return null
    const id = director.demoing && director.game ? director.game.id : feed.currentId
    return playing.find(g => g.id === id) ?? playing[0]
      ?? director.board.find(feed.isJustOver) ?? null
  }
  // Or else the next one.
  readonly property var next: feed?.nextGames[0] ?? null

  readonly property var about: ({
    teams, now: feed?.now ?? 0, others: playing.includes(tonight) ? playing.length - 1 : 0,
    table: feed?.standings ?? [], last: feed?.results[0] ?? null,
    strings: catalog, locale: Commons.I18n.formatLocale
  })
  readonly property var game: {
    if (!tonight) return next
    // The board has the score and the clock, and its reading the rest.
    const reading = (director.demoing ? director.game : feed.readings[tonight.id]) ?? tonight
    const side = name => Object.assign({}, reading[name], tonight[name])
    return Object.assign({}, reading, tonight, {
      away: side("away"), home: side("home"), seconds: Game.secondsLeft(tonight, now),
      situation: reading.situation && Object.assign({}, reading.situation, { seconds: Game.penaltyLeft(reading, now) })
    })
  }
  readonly property string which: tonight ? "barLive" : "barNext"
  readonly property string fullLine: game ? BarLine.text(BarLine.pieces(BarLine.FULL[which], game, about)) : ""

  // On a small screen with large text the whole line would run into the widgets
  // on the right.
  readonly property bool tight: !!QsWindow.window && QsWindow.window.width / Style.fontScale < 1100
  readonly property var pieces: {
    const puck = { icon: Bricks.ICONS.puck }, isPicture = piece => !!(piece.icon || piece.logo)
    if (!feed || !director) return [puck]
    if (!following && !director.demoing) return vertical ? [puck] : [puck, { text: catalog.t("pickTeams") }]
    const line = feed.config[which], told = BarLine.pieces(tight ? BarLine.brief(line) : line, game, about)
    // A bar down the side has room for one. With nothing there'd be nothing to click.
    const shown = vertical ? told.filter(isPicture).slice(0, 1) : BarLine.joined(told)
    return shown.length ? shown : [puck]
  }
  readonly property bool old: !!tonight && !director.demoing && Game.isOld(tonight, now)
  readonly property string shownLine: previewText || BarLine.text(pieces)

  Row {
    id: line
    opacity: root.old ? 0.5 : 1
    Repeater {
      // By number, so that the clock doesn't make them all anew.
      model: root.previewText !== "" ? 1 : root.pieces.length
      delegate: Part {
        id: part
        required property int index
        readonly property var piece: root.previewText ? { text: root.previewText } : root.pieces[index] ?? {}
        readonly property bool isPicture: !!(piece.icon || piece.logo)
        text: piece.icon ?? piece.text ?? ""
        hasVisualContent: true
        fixedWidth: isPicture && !root.vertical ? Style.bar.iconSlot : -1
        fixedHeight: isPicture && root.vertical ? Style.bar.iconSlot : -1
        Loader {
          anchors.centerIn: parent
          active: !!part.piece.logo
          sourceComponent: TeamBadge {
            width: Style.space(24); height: width
            abbrev: part.piece.logo ?? ""
            kitFor: root.feed.kit
            beside: Commons.Color.bar.text
          }
        }
        RadioWaves {
          anchors.centerIn: parent
          width: Math.min(parent.width, parent.height) + Style.space(2); height: width
          on: root.onAir && part.index === root.pieces.findIndex(piece => piece.icon || piece.logo)
          // Dark on a light bar, to stand out on either.
          color: Teams.luminance(Commons.Color.bar.text) > 0.4 ? "#2FD673" : "#0B7A3B"
        }
      }
    }
  }

  component Part: WidgetButton {
    bar: root.bar
    // What was left out is in the tooltip. With nobody asking, the league isn't to blame.
    tooltipText: (root.old && root.feed.updating ? catalog.t("unreachable") + "\n" : "")
      + (root.fullLine !== root.shownLine && root.fullLine ? root.fullLine + "\n" : "")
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
