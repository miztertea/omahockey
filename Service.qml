import QtQuick
import Quickshell.Hyprland
import qs.Commons
import "data"
import "data/Schedule.js" as Schedule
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
  readonly property alias radio: tuner

  Translations { id: catalog; directory: Qt.resolvedUrl("i18n") }

  Feed {
    id: league
    watching: conductor.watching; person: conductor.person; hinted: conductor.hinted; club: conductor.club
    listening: tuner.busy ? tuner.game : root.eyed
    onScreen: conductor.shown || conductor.panelShown
  }

  Director {
    id: conductor
    feed: league
    onNotice: (kind, game, side, about, to) => to.forEach(listener => {
      if (listener.service) webhooks.send(listener, kind, game, side, about)
      else notifier.send(kind, game, side, about)
    })
  }

  readonly property alias words: notifier
  Notifier {
    id: notifier
    strings: catalog; config: league.config
    kitFor: league.kit; isFavorite: conductor.isFavorite
  }
  readonly property alias hooks: webhooks
  Webhooks { id: webhooks; config: league.config; words: notifier; kitFor: league.kit }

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
    radio: tuner
    onListened: (id, side) => root.listen(id, side)
    onChanged: values => root.saveSettings(values)
    onRung: id => root.ring(id)
  }

  // ---- Radio ---------------------------------------------------------------

  property string eyed: ""              // the game on the radio's page, with nothing on
  readonly property bool onAir: tuner.link !== "" && !gameWindow.playing
  readonly property alias levels: player.levels
  Tuner { id: tuner; feed: league }
  // Goes on with everything closed, and quiet for a clip.
  Radio {
    id: player
    link: tuner.link
    name: catalog.t("radio.team").arg(tuner.team)
    quiet: !root.onAir
    onMissing: tuner.openInBrowser()
    onFailed: tuner.drop()
  }

  // On, from that side's booth or your own team's, or off if that's what is on.
  // A game you listen to is one you follow.
  function listen(id, side) {
    if (tuner.on && tuner.game === id && (!side || side === tuner.side)) { tuner.stop(); return "off" }
    tuner.tune(id, side)
    if (!Schedule.isFollowed(league.find(id), league.config)) { conductor.letBe(id); ring(id) }
    return "on"
  }
  // The one that's on, or was, or your top team's.
  function toggleRadio() {
    if (tuner.on) { tuner.stop(); return "off" }
    const id = tuner.likely()
    if (id) return listen(id, id === tuner.game ? tuner.side : "")
    openMenu("radio")
    return "nothing on the air"
  }

  Hotkeys {
    id: keys
    strings: catalog
    hotkeys: league.config.hotkeys
    onPressed: action => ({
      scorebug: conductor.toggle, panel: conductor.toggleTray, pin: conductor.togglePin,
      radio: root.toggleRadio, games: conductor.toggleList, menu: () => root.openMenu("")
    })[action]()
  }

  // They live in the widget's entry in shell.json.
  function saveSettings(values) {
    const entry = Object.assign({}, settings, values, { id: "miztertea.omahockey" })
    // Here first, so everything answers at once; the file follows.
    settings = entry
    if (shell && typeof shell.updateEntryInline === "function") shell.updateEntryInline(entry.id, entry)
  }

  // Switches one game's bell. On, it's followed like a favorite's, whoever plays;
  // off, it stays quiet.
  function ring(id) {
    const game = league.find(id)
    if (!game || Schedule.isPast(game, Date.now())) return "no such game"
    const games = Schedule.switchBell(game, league.config)
    const follow = Object.assign({}, league.config, { games })
    if (Schedule.isFollowed(game, follow)) league.keep(game); else conductor.holdOn(id)
    saveSettings({ games })
    // It isn't somebody else's any more.
    if (league.guest === id && Schedule.isFollowed(game, follow)) league.select(id)
    return Schedule.hasBell(game, follow) ? "on" : "off"
  }

  // The bells of games that are long over.
  Connections {
    target: league
    function onScheduleChanged() { Qt.callLater(root.tidyBells) }
  }
  function tidyBells() {
    const { games } = league.config, kept = {}
    Object.keys(games).forEach(id => {
      const game = league.find(id)
      if (!game || !(Schedule.isPast(game, Date.now()) || game.state === "CNCL")) kept[id] = games[id]
    })
    if (Object.keys(kept).length < Object.keys(games).length) saveSettings({ games: kept })
  }

  // For the bar widget on that screen.
  signal menuRequested(string screen, string tab)
  function openMenu(tab) { menuRequested(Hyprland.focusedMonitor?.name ?? "", tab) }

  ShellIpc {
    target: "omahockey"
    function toggle(): string { return conductor.toggle() }
    function tray(): string { return conductor.toggleTray() }
    function pin(): string { return conductor.togglePin() }
    function radio(): string { return root.toggleRadio() }
    function list(): string { return conductor.toggleList() }
    function select(id: string): string { return conductor.select(id) ? "ok" : "not on now" }
    function show(id: string): string { return conductor.showGame(id) }
    function bell(id: string): string { return root.ring(id) }
    function resize(): string { return conductor.toggleArranging() }
    function refresh(): string { league.refresh(); return "ok" }
    function card(tab: string): string { root.openMenu(tab); return "ok" }
    function demo(name: string): string { return conductor.demo(name) }
    // What each notification looks like, whatever the settings.
    function notify(kind: string): string {
      if (!notifier.kinds.includes(kind)) return "one of: " + notifier.kinds.join(" ")
      notifier.sendSample(kind, league.config.teams)
      return "ok"
    }
    function state(): string {
      return JSON.stringify({
        shown: conductor.shown, teams: league.config.teams, favorites: league.config.favorites,
        games: league.config.games,
        game: conductor.game && Object.assign({}, conductor.game, { plays: undefined }),
        board: conductor.board, next: league.nextGames[0] ?? null
      })
    }
  }
}
