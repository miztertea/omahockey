import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../data/Game.js" as Game
import "../data/Schedule.js" as Schedule
import "../data/Teams.js" as Teams
import "../lib"
import "../lib/Format.js" as Format
import "../lib/Month.js" as Month
import "../lib/Roam.js" as Roam
import "../lib/Skins.js" as Skins
import "../lib/Settings.js" as Settings
import "calendar"
import "controls"

// The whole season, a month at a time: the games you follow, everybody's, a
// division's or one team's, with the picked day's beside it.
Column {
  id: root

  required property var strings
  required property var feed
  property string shownId: ""           // the game on the scorebug
  signal picked(string id)
  signal rung(string id)

  readonly property var config: feed.config
  readonly property string locale: Commons.I18n.formatLocale
  readonly property int firstDay: Qt.locale(locale).firstDayOfWeek

  // ---- Which games ---------------------------------------------------------

  // "mine", "all", a division, or a team.
  property string filter: feed.following ? "mine" : "all"
  readonly property string team: Teams.find(filter) ? filter : ""
  readonly property bool isDivision: Teams.DIVISIONS.includes(filter)
  // Told from the side of these: that team, or your own.
  readonly property var ours: team ? [team] : config.teams
  function has(abbrev) {
    return filter === "mine" ? config.teams.includes(abbrev)
      : abbrev === filter || Teams.find(abbrev)?.division === filter
  }
  function matches(game) {
    return filter === "all" || (filter === "mine" ? Schedule.isFollowed(game, config)
      : has(game.away) || has(game.home))
  }

  readonly property var byDay: Month.byDay(Schedule.join([feed.season.games, feed.games], 3000)
    .filter(game => !Game.isCalledOff(game.state)))
  // As { matching, others }.
  function on(ms) {
    const games = byDay[Month.key(ms)] ?? []
    const matching = games.filter(matches), others = games.filter(game => !matching.includes(game))
    return { matching, others }
  }
  readonly property var chosen: on(day)
  readonly property var ofMonth: days.filter(ms => Month.first(ms) === month)
    .reduce((games, ms) => games.concat(on(ms).matching), [])

  // ---- In whose colors -----------------------------------------------------

  // The whole page is dressed as this team, down to what's behind it: see Menu.
  readonly property var skin: ours[0] ? feed.kit(ours[0]) : null
  readonly property color accent: Skins.accentOn(skin, Commons.Color)

  // ---- Which days ----------------------------------------------------------

  readonly property real today: Month.noon(feed.now)
  property real day: today
  property int page: 0                  // months from now
  readonly property real month: Month.first(today, page)
  readonly property var days: Month.days(month, firstDay)
  readonly property real lastDay: days[days.length - 1]
  // From September, with the first games that don't count, to the last that's
  // known.
  readonly property int firstPage: -((new Date(today).getMonth() + 4) % 12)
  readonly property bool atEnd: !!feed.season.end && !Object.keys(byDay).some(key => key > Month.key(lastDay))

  // The next of that team's, or of those you follow, whatever is shown.
  readonly property string nextUp: {
    const isIt = game => !Game.isFinal(game.state)
      && (team ? Schedule.teamsOf(game).includes(team) : Schedule.isFollowed(game, config))
    const from = Month.key(today)
    return Object.keys(byDay).sort().find(key => key >= from && byDay[key].some(isIt)) ?? ""
  }

  // A day more either way, as the league's day isn't always yours.
  readonly property var span: [Month.key(Month.noon(days[0], -1)), Month.key(Month.noon(lastDay, 1))]
  onSpanChanged: feed.season.reach(...span)
  Component.onCompleted: feed.season.reach(...span)
  Component.onDestruction: feed.season.span = null
  readonly property bool loading: !feed.season.knows(Month.key(day))

  function turn(pages) {
    if (page + pages < firstPage || pages > 0 && atEnd) return
    page += pages
    day = page ? month : today
  }
  function goTo(ms) {
    const [to, now] = [ms, today].map(time => new Date(time))
    const next = (to.getFullYear() - now.getFullYear()) * 12 + to.getMonth() - now.getMonth()
    if (next < firstPage || ms > lastDay && atEnd) return
    day = ms
    if (!days.includes(ms)) page = next
  }
  function goToday() { page = 0; day = today }
  // The keyboard goes along, if it was on a day.
  onDayChanged: Qt.callLater(() => {
    if (sheet.activeFocus) cells.itemAt(days.findIndex(ms => Month.key(ms) === Month.key(day)))?.forceActiveFocus()
  })
  // Whether it was one of ours.
  function press(event) {
    const key = Roam.arrow(event, Util.readingKey(event, true))
    const step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 }[key]
    const pages = { [Qt.Key_PageUp]: -1, [Qt.Key_PageDown]: 1 }[event.key]
    // On anything but a day they go to what's next to it.
    if (step && !sheet.activeFocus && root.Window.activeFocusItem?.activeFocusOnTab) return false
    if (step) goTo(Month.noon(day, step))
    else if (pages) turn(pages)
    else if (event.key === Qt.Key_Home) goToday()
    else return false
    return true
  }

  // ---- The page ------------------------------------------------------------

  readonly property real bodyH: Style.space(530)
  spacing: Style.space(12)

  Banner {
    id: banner
    feed: root.feed
    team: root.ours[0] ?? ""
    textX: back.x + back.width + Style.space(8)
    textW: Style.space(290)
    icon: Settings.PAGE_ICONS.calendar
    title: Format.date(root.month, root.locale, "MMMM yyyy")
    about: {
      const { strings, filter, team, ofMonth } = root
      if (root.loading && !ofMonth.length) return ""
      if (teams.hovered) return strings.t("calendar.only").arg(Teams.nickname(teams.hovered))
      const games = strings.tn("calendar.games", ofMonth.length).arg(Commons.I18n.formatNumber(ofMonth.length))
      if (team) {
        const home = Commons.I18n.formatNumber(ofMonth.filter(game => game.home === team).length)
        return strings.t("calendar.ofTeam").arg(games).arg(Teams.nickname(team)).arg(home)
      }
      if (root.isDivision) return strings.t("calendar.ofDivision").arg(games).arg(strings.t("division." + filter))
      return strings.t(filter === "all" ? "calendar.ofAll" : "calendar.ofMine").arg(games)
    }
    Turn {
      id: back
      x: banner.stage + Style.space(20)
      enabled: root.page > root.firstPage
      text: Commons.I18n.rightToLeft ? "\u{F0142}" : "\u{F0141}"
      key: "Page Up"
      onClicked: root.turn(-1)
    }
    Turn {
      id: onward
      x: banner.textX + banner.textW + Style.space(8)
      enabled: !root.atEnd
      text: Commons.I18n.rightToLeft ? "\u{F0141}" : "\u{F0142}"
      key: "Page Down"
      onClicked: root.turn(1)
    }
    Turn {
      x: onward.x + onward.width + Style.space(12)
      width: Style.space(76)
      enabled: root.day !== root.today || root.page !== 0
      text: root.strings.t("today")
      font.pixelSize: Style.font.body
      key: "Home"
      onClicked: root.goToday()
    }
  }
  // Solid, to stand out on any team's colors.
  component Turn: Rectangle {
    id: turn
    property alias text: words.text
    required property string key          // that does the same
    property alias font: words.font
    signal clicked()
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(40); height: Style.space(40)
    radius: Style.cornerRadius
    opacity: enabled ? 1 : 0.4
    color: press.containsMouse ? "#FFFFFF" : "#B3000000"
    border { width: 1; color: "#80FFFFFF" }
    activeFocusOnTab: true
    Keys.onSpacePressed: clicked()
    Keys.onReturnPressed: clicked()
    FocusRing { border.color: "#FFFFFF" }
    PanelToolTip { visible: press.containsMouse || turn.activeFocus; text: turn.key }
    Behavior on color { ColorAnimation { duration: Style.duration(120) } }
    Label {
      id: words
      anchors.centerIn: parent
      color: press.containsMouse ? "#111111" : "#FFFFFF"
      font { pixelSize: Style.font.display; bold: true }
    }
    ClickArea { id: press; onClicked: turn.clicked() }
  }

  Column {
    width: parent.width
    spacing: Style.space(6)
    Segments {
      width: parent.width
      stretch: true
      options: ["mine", "all"].map(value => ({ value, label: root.strings.t("calendar." + value) }))
        .concat(Teams.DIVISIONS.map(value => ({ value, label: root.strings.t("division." + value) })))
      value: root.filter
      accent: root.accent
      onPicked: value => root.filter = value
    }
    TeamStrip {
      id: teams
      width: parent.width
      kitFor: root.feed.kit
      isOn: root.has
      accent: root.accent
      // Again for the same one lets go of it.
      onPicked: abbrev => root.filter = root.team === abbrev ? (root.feed.following ? "mine" : "all") : abbrev
    }
  }

  Row {
    width: parent.width
    spacing: Style.space(16)

    FocusScope {
      id: sheet
      readonly property real gap: Style.space(4)
      readonly property real cellW: (width - 6 * gap) / 7
      readonly property real cellH: (height - names.height) / (root.days.length / 7) - gap
      width: Math.round((parent.width - parent.spacing) * 0.66); height: root.bodyH

      Row {
        id: names
        height: Style.space(18)
        spacing: sheet.gap
        Repeater {
          model: 7
          delegate: Label {
            required property int index
            width: sheet.cellW
            horizontalAlignment: Text.AlignHCenter
            text: Qt.locale(root.locale).dayName((root.firstDay + index) % 7, Locale.ShortFormat)
            font { pixelSize: Style.font.bodySmall; bold: true }
            muted: true
          }
        }
      }
      Grid {
        y: names.height + sheet.gap
        columns: 7
        spacing: sheet.gap
        Repeater {
          id: cells
          // By number, so that turning a page doesn't start over.
          model: root.days.length
          delegate: Day {
            id: cell
            required property int index
            readonly property var games: root.on(ms)
            ms: root.days[index] ?? root.today
            width: sheet.cellW; height: sheet.cellH
            opacity: Month.first(ms) === root.month ? 1 : 0.45
            on: Month.key(ms) === Month.key(root.day)
            // Gold is for the next game, whoever is on the page.
            accent: Commons.Color.popups.text
            isToday: ms === root.today
            past: ms < root.today
            isNext: Month.key(ms) === root.nextUp
            strings: root.strings
            feed: root.feed
            matching: games.matching
            others: games.others.length
            ours: root.ours
            // One game stands for the day, or how many there are.
            counted: root.filter === "all" || root.isDivision
            playing: !root.isDivision ? []
              : matching.reduce((teams, game) => teams.concat(Schedule.teamsOf(game)), []).filter(root.has)
            onClicked: root.day = ms
          }
        }
      }
    }

    Section {
      id: list
      width: parent.width - sheet.width - parent.spacing; height: root.bodyH
      title: Format.date(root.day, root.locale, "dddd, MMMM d")
      accent: root.accent
      Column {
        id: rows
        // All of them fit, however many: sixteen is the most the league plays.
        readonly property real gap: Style.space(5)
        readonly property int count: root.chosen.matching.length + root.chosen.others.length
        readonly property real each: (root.bodyH - Style.space(100)) / Math.max(1, count) - gap
        width: parent.width
        spacing: gap
        Games { games: root.chosen.matching }
        Label {
          visible: root.chosen.others.length > 0
          topPadding: root.chosen.matching.length ? Style.space(4) : 0
          text: root.strings.t("calendar.others")
          font.pixelSize: Style.font.bodySmall
          muted: true
        }
        Games { games: root.chosen.others }
        Label {
          visible: !rows.count
          text: root.strings.t(root.feed.whyEmpty(!root.loading, "calendar.none"))
          muted: true
        }
      }
    }
  }

  SystemClock { id: clock; enabled: root.chosen.matching.concat(root.chosen.others).some(g => Game.isLive(g.state)) }

  component Games: GameRows {
    property var games: []
    lines: games.map(root.feed.lineOf)
    strings: root.strings
    feed: root.feed
    now: clock.date.getTime()
    selected: root.shownId
    rowH: rows.each
    onPicked: id => root.picked(id)
    onRung: id => root.rung(id)
  }
}
