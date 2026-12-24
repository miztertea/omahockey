import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model
import "League.js" as League

// The score or the next game in the bar. Left click shows or hides the
// scorebug, right click opens a card with the games and the settings.
BarWidget {
  id: root
  moduleName: "miztertea.omahockey"

  readonly property var service: bar && bar.shell ? bar.shell.serviceFor(moduleName) : null
  readonly property var feed: service ? service.feed : null
  readonly property var director: service ? service.director : null
  readonly property var teams: feed ? feed.config.teams : []
  readonly property bool acceptsUnderFullscreen: true

  // For `omarchy agent look plugin --set previewText=...`.
  property string previewText: ""

  property bool popupOpen: false
  property string tab: "games"
  // open, close and opened are also how `omarchy-shell shell summon` works it.
  readonly property bool opened: popupOpen
  function open() { openCard() }
  function close() { popupOpen = false }
  function openCard() {
    tab = teams.length ? "games" : "settings"
    popupOpen = true
  }

  Connections {
    target: root.service
    function onCardRequested(screen, tab) {
      var here = root.QsWindow.window ? root.QsWindow.window.screen : null
      if (here && screen && here.name !== screen) return
      if (root.popupOpen) { root.close(); return }
      root.openCard()
      if (tab === "games" || tab === "settings") root.tab = tab
    }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Translations { id: catalog; directory: Qt.resolvedUrl("i18n") }

  // ---- Settings ----------------------------------------------------------

  // They live in the widget's entry in shell.json; the service, which has no
  // entry of its own, gets them from here. Later, so the bar has put them in:
  // a new widget starts out with none.
  function pushSettings() { if (service) service.settings = settings }
  onSettingsChanged: Qt.callLater(pushSettings)
  onServiceChanged: Qt.callLater(pushSettings)

  function saveSettings(values) {
    var entry = { id: moduleName }
    for (var k in settings) if (k !== "id") entry[k] = settings[k]
    for (k in values) entry[k] = values[k]
    // Here first, so the card answers the click; the file follows.
    settings = entry
    if (bar && bar.shell && typeof bar.shell.updateEntryInline === "function")
      bar.shell.updateEntryInline(moduleName, entry)
  }

  // ---- Label ---------------------------------------------------------------

  readonly property var loc: Qt.locale(Commons.I18n.formatLocale)

  function when(g) {
    var d = new Date(g.start), now = new Date(feed.now)
    var days = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate())
      - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 86400000)
    var date = days === 0 ? catalog.t("today") : days === 1 ? catalog.t("tomorrow")
      : d.toLocaleDateString(loc, days < 7 ? "ddd" : "ddd MMM d")
    return date + " " + (g.tbd ? catalog.t("tbd") : League.plainSpaces(d.toLocaleTimeString(loc, Locale.ShortFormat)))
  }

  // With one team it goes without saying which one.
  function matchup(g) {
    if (teams.length > 1) return catalog.t("matchup").arg(g.away).arg(g.home)
    return g.home === teams[0] ? catalog.t("vs").arg(g.away) : catalog.t("at").arg(g.home)
  }

  function periodName(g) {
    var key = Model.periodKey(g)
    return key === "period.otN" ? catalog.t(key).arg(g.period - g.maxRegulation) : catalog.t(key)
  }

  function scoreLine(m) {
    return m.away.abbrev + " " + m.away.score + "–" + m.home.score + " " + m.home.abbrev
  }

  function describe(m) {
    if (Model.isLive(m.state)) {
      if (m.period < 1) return scoreLine(m) + " · " + catalog.t("live")
      var p = periodName(m)
      return scoreLine(m) + " · " + (m.intermission ? catalog.t("intermission").arg(p)
        : m.periodType === "SO" ? p : p + " " + Model.mmss(m.seconds))
    }
    if (Model.isFinal(m.state)) {
      var extra = m.period > 0 ? periodName(m) : catalog.t(m.periodType === "SO" ? "period.so" : "period.ot")
      return (m.periodType === "REG" ? catalog.t("final") : catalog.t("finalExtra").arg(extra)) + " · " + scoreLine(m)
    }
    return catalog.t("matchup").arg(m.away.abbrev).arg(m.home.abbrev) + " · " + catalog.t("pregame")
  }

  readonly property bool gameOn: !!director && (director.demoActive || (!!feed && !!feed.current))
  // Nobody to follow yet: always say so.
  readonly property bool showText: !vertical && (previewText !== "" || !teams.length
    || feed.config.barText === "always" || (feed.config.barText === "live" && gameOn))

  readonly property string label: {
    if (previewText !== "") return previewText
    if (!feed || !director) return ""
    if (!teams.length && !director.demoActive) return catalog.t("pickTeams")
    var board = director.board
    var on = board.filter(function(m) { return Model.isLive(m.state) || m.state === "PRE" })
    var id = director.demoActive && director.live ? director.live.id : feed.currentId
    for (var i = 0; i < on.length; i++)
      if (on[i].id === id) return describe(on[i]) + (on.length > 1 ? "  +" + (on.length - 1) : "")
    // Last night's score gives way to a game later today.
    var next = feed.nextGames[0]
    for (i = 0; i < board.length; i++)
      if (Model.isFinal(board[i].state) && feed.now - board[i].start < 8 * 3600000) return describe(board[i])
    if (next) return matchup(next) + " · " + when(next)
    return ""
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // With the puck alone, which is all a bar down the side has room for, the
    // rest is in the tooltip.
    text: "\u{F0879}" + (root.label && root.showText ? "  " + root.label : "")
    active: !!root.director && root.director.goalFlash
    tooltipText: (!root.showText && root.label ? root.label + "\n" : "")
      + catalog.t(root.teams.length ? "tooltip" : "tooltipEmpty")
    onPressed: function(mouseButton) {
      if (root.popupOpen) root.popupOpen = false
      else if (mouseButton === Qt.RightButton || !root.teams.length || !root.director) root.openCard()
      else if (root.director.toggle() === "nothing to show") root.openCard()
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(380))
    contentHeight: popup.fittedContentHeight(tabs.height + Style.space(10) + page.contentHeight)

    Column {
      anchors.fill: parent
      spacing: Style.space(10)

      ButtonGroup {
        id: tabs
        foreground: Commons.Color.popups.text
        background: Commons.Color.popups.background
        options: [{ value: "games", label: catalog.t("tab.games") }, { value: "settings", label: catalog.t("tab.settings") }]
        value: root.tab
        onChanged: function(value) { root.tab = value; page.contentY = 0 }
      }

      // Scrolls on a screen too short for it.
      Flickable {
        id: page
        width: parent.width
        height: parent.height - tabs.height - parent.spacing
        contentHeight: root.tab === "games" ? games.implicitHeight : options.implicitHeight
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds

        GamesTab {
          id: games
          visible: root.tab === "games"
          width: page.width
          strings: catalog
          feed: root.feed
          board: root.director ? root.director.board : []
          shownId: root.director && root.director.bugShown && root.director.live ? root.director.live.id : ""
          onPicked: function(id) { if (root.director && root.director.select(id)) root.close() }
        }
        SettingsTab {
          id: options
          visible: root.tab === "settings"
          width: page.width
          strings: catalog
          feed: root.feed
          onChanged: function(values) {
            root.saveSettings(values)
            // Out of the way, so the scorebug's ends can be dragged.
            if (values.size === "custom" && root.director) { root.close(); root.director.offerSizing() }
          }
        }
      }
    }
  }
}
