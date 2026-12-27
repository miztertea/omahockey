import QtQuick
import Quickshell.Hyprland
import qs.Commons
import "data"
import "lib/Demo.js" as Demo
import "scorebug"

// The plugin's long-lived half: the league's feed, the director who decides
// what's on, and the window the scorebug is in. The bar widget hands it the
// settings, and gets everything it shows from here.
Item {
  id: root

  property var shell: null              // set by Omarchy
  property alias settings: league.settings
  readonly property alias feed: league
  readonly property alias director: conductor
  readonly property alias window: scorebugWindow
  readonly property alias hotkeys: keys

  Translations { id: catalog; directory: Qt.resolvedUrl("i18n") }

  Feed { id: league; watching: conductor.watching; person: conductor.person; club: conductor.club }

  Director {
    id: conductor
    feed: league
    onNotice: (kind, game, side) => notifier.send(kind, game, side)
  }

  Notifier { id: notifier; strings: catalog; kitFor: league.kit; isFavorite: conductor.isFavorite }

  ScorebugWindow {
    id: scorebugWindow
    feed: league
    director: conductor
    strings: catalog
    onChanged: values => root.saveSettings(values)
  }

  GameWindow {
    id: gameWindow
    config: league.config
    director: conductor
    dock: scorebugWindow
    onChanged: values => root.saveSettings(values)
  }

  // Goes on with the panel closed, and quiet for a clip.
  Radio {
    link: conductor.radioLink
    name: catalog.t("radio.team").arg(conductor.game?.[conductor.radio]?.abbrev ?? "")
    quiet: gameWindow.playing
    onMissing: conductor.openRadio()
    onFailed: conductor.loseRadio("failed")
  }

  Hotkeys {
    id: keys
    strings: catalog
    hotkeys: league.config.hotkeys
    onPressed: action => ({
      scorebug: conductor.toggle, panel: conductor.toggleTray, pin: conductor.togglePin,
      radio: () => conductor.toggleRadio(""), games: conductor.toggleList, menu: () => root.openMenu("")
    })[action]()
  }

  // They live in the widget's entry in shell.json.
  function saveSettings(values) {
    const entry = Object.assign({}, settings, values, { id: "miztertea.omahockey" })
    // Here first, so everything answers at once; the file follows.
    settings = entry
    if (shell && typeof shell.updateEntryInline === "function") shell.updateEntryInline(entry.id, entry)
  }

  // For the bar widget on that screen.
  signal menuRequested(string screen, string tab)
  function openMenu(tab) { menuRequested(Hyprland.focusedMonitor?.name ?? "", tab) }
  // The bracket shows last spring's, to see a full one.
  property bool playoffsDemo: false

  ShellIpc {
    target: "omahockey"
    function toggle(): string { return conductor.toggle() }
    function tray(): string { return conductor.toggleTray() }
    function pin(): string { return conductor.togglePin() }
    function radio(): string { return conductor.toggleRadio("") }
    function list(): string { return conductor.toggleList() }
    function select(id: string): string { return conductor.select(id) ? "ok" : "not on now" }
    function show(id: string): string { return conductor.showGame(id) }
    function resize(): string { return conductor.toggleArranging() }
    function refresh(): string { league.refresh(); return "ok" }
    function card(tab: string): string {
      root.openMenu(tab)
      return "ok"
    }
    function demo(name: string): string {
      root.playoffsDemo = name === "playoffs"
      return root.playoffsDemo ? card("playoffs") : conductor.demo(name)
    }
    // What each notification looks like, whatever the settings.
    function notify(kind: string): string {
      if (!notifier.kinds.includes(kind)) return "one of: " + notifier.kinds.join(" ")
      const game = Demo.game({ final: "won", overtime: "ot" }[kind] || "live")
      const side = { goal: "home", against: "away", final: "home" }[kind] || ""
      if (kind === "soon") game.start = Date.now() + 15 * 60000
      notifier.send(kind, game, side)
      return "ok"
    }
    function state(): string {
      return JSON.stringify({
        shown: conductor.shown, teams: league.config.teams, favorites: league.config.favorites,
        game: conductor.game, board: conductor.board, next: league.nextGames[0] ?? null
      })
    }
  }
}
