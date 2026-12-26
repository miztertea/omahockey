import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "data/Game.js" as Game
import "data/Schedule.js" as Schedule
import "lib/Format.js" as Format
import "menu"

// The puck in the bar, with the score or the next game beside it. Left click
// shows or hides the scorebug, right click opens the menu.
BarWidget {
  id: root
  moduleName: "miztertea.omahockey"

  readonly property var service: bar?.shell?.serviceFor(moduleName) ?? null
  readonly property var feed: service?.feed ?? null
  readonly property var director: service?.director ?? null
  readonly property var teams: feed?.config.teams ?? []
  readonly property bool acceptsUnderFullscreen: true

  // For `omarchy agent look plugin --set previewText=...`.
  property string previewText: ""

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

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
    popupOpen = true
  }
  function close() { popupOpen = false }

  // Another panel in the bar is opening, and its card takes over from this one.
  property bool popoutSwitchClosing: false
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    popupOpen = false
    Qt.callLater(() => { popoutSwitchClosing = false })
  }

  Connections {
    target: root.service
    function onMenuRequested(screen, tab) {
      const here = root.QsWindow.window?.screen?.name
      if (here && screen && here !== screen) return
      if (root.popupOpen) root.close()
      else root.open(tab)
    }
  }

  Loader {
    id: menu
    active: root.service !== null
    sourceComponent: Menu {
      service: root.service
      strings: catalog
      anchorItem: root
      bar: root.bar
      owner: root
      open: root.popupOpen
      onDismissed: root.close()
    }
  }

  // ---- Text ----------------------------------------------------------------

  readonly property bool gameOn: !!director && (director.demoing || feed.current !== null)
  // Nobody to follow yet: always say so.
  readonly property bool textShown: !vertical && (previewText !== "" || !teams.length
    || (gameOn ? feed.config.barLive : feed.config.barNext) !== "puck")
  // On a small screen with large text the whole line would run into the widgets
  // on the right: just the teams and the score, then.
  readonly property bool tight: !vertical && !!QsWindow.window && QsWindow.window.width / Style.fontScale < 1100
  readonly property string line: describe(false)

  function describe(brief) {
    if (previewText !== "") return previewText
    if (!director) return ""
    if (!teams.length && !director.demoing) return catalog.t("pickTeams")

    const board = director.board
    const on = board.filter(g => Game.isLive(g.state) || g.state === "PRE")
    const id = director.demoing && director.game ? director.game.id : feed.currentId
    const current = on.find(g => g.id === id)
    const more = on.length > 1 && !brief ? "  +" + (on.length - 1) : ""
    if (current) return gameText(current, brief || feed.config.barLive === "score") + more

    // Last night's score gives way to a game later today.
    const over = board.find(g => Schedule.isRecent(g, feed.now))
    if (over) return gameText(over, brief)
    return director.nextGame ? nextText(director.nextGame, brief) : ""
  }

  // One of tonight's: see Schedule.board.
  function gameText(game, brief) {
    const live = Game.isLive(game.state), over = Game.isFinal(game.state), score = Format.score(game)
    const matchup = catalog.t("matchup").arg(game.away.abbrev).arg(game.home.abbrev)
    if (brief) return live || over ? score : matchup
    if (over) return Format.final(game, catalog) + " · " + score
    if (!live) return matchup + " · " + catalog.t("pregame")
    if (game.period < 1) return score + " · " + catalog.t("live")
    const period = Format.period(game, catalog)
    return score + " · " + (game.intermission ? catalog.t("intermission").arg(period)
      : game.periodType === "SO" ? period : period + " " + Format.clock(game.seconds))
  }

  // With one team it goes without saying which one.
  function nextText(game, brief) {
    const { away, home, start } = game, locale = Commons.I18n.formatLocale
    const matchup = teams.length > 1 ? catalog.t("matchup").arg(away).arg(home)
      : home === teams[0] ? catalog.t("vs").arg(away) : catalog.t("at").arg(home)
    if (brief) return matchup
    if (feed.config.barNext === "countdown" && !game.tbd) {
      return matchup + " · " + Format.countdown(start - feed.now, catalog)
    }
    const days = Format.daysBetween(feed.now, start)
    const day = days > 1 && days < 7 ? Format.date(start, locale, "ddd") : Format.day(start, feed.now, catalog, locale)
    return matchup + " · " + day + " " + Format.startTime(game, catalog, locale)
  }

  WidgetButton {
    id: button
    readonly property string puck: "\u{F0879}"
    readonly property string shownText: root.tight ? root.describe(true) : root.line
    readonly property bool cutShort: !root.textShown || root.tight

    anchors.fill: parent
    bar: root.bar
    text: puck + (root.textShown && shownText ? "  " + shownText : "")
    // What there's no room for is in the tooltip.
    tooltipText: (cutShort && root.line ? root.line + "\n" : "")
      + catalog.t(root.teams.length ? "tooltip" : "tooltipEmpty")
    active: !!root.director && root.director.goalFlash
    onPressed: mouseButton => {
      if (root.popupOpen) root.close()
      else if (mouseButton === Qt.RightButton || !root.teams.length) root.open()
      else if (root.director.toggle() === "nothing to show") root.open()
    }
  }
}
