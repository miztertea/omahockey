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
import "../lib/Settings.js" as Settings
import "controls"

// Every game to come, a month at a time: your own on the days, in their colors,
// and all of the picked day's beside it.
Column {
  id: root

  required property var strings
  required property var feed
  property string shownId: ""           // the game on the scorebug
  signal picked(string id)
  signal rung(string id)
  signal leaving()

  readonly property string locale: Commons.I18n.formatLocale
  readonly property int firstDay: Qt.locale(locale).firstDayOfWeek
  readonly property real today: Month.noon(feed.now)
  property real day: today
  property int page: 0                  // months from now
  readonly property real month: Month.first(today, page)
  // The first page has no use for the weeks that are gone.
  readonly property var days: page ? Month.days(month, firstDay) : Month.ahead(today, firstDay)
  readonly property real lastDay: days[days.length - 1]
  readonly property var byDay: Month.byDay(Schedule.join([feed.further, feed.games], 3000)
    .filter(game => !Game.isCalledOff(game.state)))
  readonly property var games: byDay[Month.key(day)] ?? []
  // The season ends on this page, as far as anybody knows.
  readonly property bool atEnd: !feed.horizon && !Object.keys(byDay).some(key => key > Month.key(lastDay))

  // A few days more, as the league's day isn't always yours.
  readonly property string until: Month.key(Month.noon(lastDay, 1))
  onUntilChanged: feed.reach(until)
  Component.onCompleted: feed.reach(until)

  function turn(pages) {
    if (page + pages < 0 || pages > 0 && atEnd) return
    page += pages
    day = Math.max(today, month)
  }
  function goTo(ms) {
    if (ms < today || ms > lastDay && atEnd) return
    day = ms
    if (days.includes(ms)) return
    const [to, now] = [ms, today].map(time => new Date(time))
    page = (to.getFullYear() - now.getFullYear()) * 12 + to.getMonth() - now.getMonth()
  }
  // Whether it was one of ours.
  function press(event) {
    const step = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 }[Util.readingKey(event)]
    const months = { [Qt.Key_PageUp]: -1, [Qt.Key_PageDown]: 1 }[event.key]
    if (step) goTo(Month.noon(day, step))
    else if (months) turn(months)
    else if (event.key === Qt.Key_Home) goTo(today)
    else return false
    return true
  }

  readonly property real bodyH: Style.space(544)
  spacing: Style.space(12)

  SystemClock { id: clock; enabled: root.games.some(({ state }) => Game.isLive(state)) }

  Banner {
    id: banner
    feed: root.feed
    icon: Settings.PAGE_ICONS.calendar
    title: {
      const name = (ms, format) => Format.date(ms, root.locale, format), next = Month.first(root.lastDay)
      if (root.page || next === root.month) return name(root.month, "MMMM yyyy")
      return name(root.month, "MMMM") + " – " + name(next, "MMMM yyyy")
    }
    about: root.strings.t("calendar.about")
    Row {
      anchors { right: parent.right; rightMargin: Style.space(16); verticalCenter: parent.verticalCenter }
      spacing: Style.space(4)
      Turn {
        enabled: root.page > 0
        iconText: Commons.I18n.rightToLeft ? "\u{F0142}" : "\u{F0141}"
        tooltipText: root.strings.t("calendar.before")
        onClicked: root.turn(-1)
      }
      Turn {
        enabled: !root.atEnd
        iconText: Commons.I18n.rightToLeft ? "\u{F0141}" : "\u{F0142}"
        tooltipText: root.strings.t("calendar.after")
        onClicked: root.turn(1)
      }
      Turn {
        iconText: "\u{F0156}"
        tooltipText: root.strings.t("calendar.back")
        onClicked: root.leaving()
      }
    }
  }
  component Turn: PanelActionButton {
    foreground: banner.ink
    opacity: enabled ? 1 : 0.35
    fontSize: Style.font.display
    size: Style.space(40)
  }

  Row {
    width: parent.width
    spacing: Style.space(16)

    Item {
      id: sheet
      readonly property real gap: Style.space(4)
      readonly property real cellW: (width - 6 * gap) / 7
      readonly property real cellH: (height - names.height) / (root.days.length / 7) - gap
      width: Math.round((parent.width - parent.spacing) * 0.64); height: root.bodyH

      Row {
        id: names
        height: Style.space(22)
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
          // By number, so that turning a page doesn't start over.
          model: root.days.length
          delegate: Day { required property int index; ms: root.days[index] ?? root.today }
        }
      }
    }

    Section {
      id: list
      width: parent.width - sheet.width - parent.spacing; height: root.bodyH
      title: Format.date(root.day, root.locale, "dddd, MMMM d")
      Column {
        id: rows
        // All of them fit, however many: sixteen is the most the league plays.
        readonly property real gap: Style.space(5)
        readonly property real each: (root.bodyH - Style.space(76)) / Math.max(1, root.games.length) - gap
        width: parent.width
        spacing: gap
        Repeater {
          model: ScriptModel {
            values: root.games
              .map(game => Schedule.line(game, root.feed.readings[game.id] ?? root.feed.others[game.id]))
            objectProp: "id"
          }
          delegate: GameRow {
            required property var modelData
            entry: modelData
            strings: root.strings
            feed: root.feed
            unit: Math.min(width / 380, rows.each / 34)
            now: clock.date.getTime()
            selected: modelData.id === root.shownId
            onPicked: root.picked(modelData.id)
            onRung: root.rung(modelData.id)
          }
        }
        Label {
          visible: !root.games.length
          text: root.strings.t(root.feed.horizon && Month.key(root.day) >= root.feed.horizon
            ? "calendar.loading" : "calendar.none")
          muted: true
        }
      }
    }
  }

  // A day, painted for the game of yours that's most important.
  component Day: Tile {
    id: cell
    required property real ms
    readonly property bool past: ms < root.today
    readonly property bool outside: root.page > 0 && Month.first(ms) !== root.month
    readonly property var mine: (root.byDay[Month.key(ms)] ?? []).filter(g => Schedule.isFollowed(g, root.feed.config))
      .sort((a, b) => Schedule.rank(a, root.feed.config) - Schedule.rank(b, root.feed.config))
    readonly property var game: past ? null : mine[0] ?? null
    readonly property bool ours: !!game && Schedule.isOurs(game, root.feed.config)
    readonly property bool atHome: !game || Teams.topSide({ away: { abbrev: game.away }, home: { abbrev: game.home } },
      root.feed.config.teams) === "home"
    readonly property var kit: game ? root.feed.kit(atHome ? game.home : game.away) : null
    readonly property color ink: kit ? Teams.textOn(kit.primary) : Commons.Color.popups.text

    width: sheet.cellW; height: sheet.cellH
    enabled: !past
    opacity: past ? 0.35 : outside ? 0.55 : 1
    on: Month.key(ms) === Month.key(root.day)
    clip: true
    onClicked: root.day = ms

    Rectangle {
      visible: cell.kit !== null
      anchors { fill: parent; margins: cell.on ? Style.space(3) : 0 }
      radius: Math.max(0, cell.radius - anchors.margins)
      clip: true
      // Quiet for one with its bell off.
      opacity: !cell.game || Schedule.hasBell(cell.game, root.feed.config) ? 1 : 0.5
      gradient: Gradient {
        GradientStop { position: 0; color: cell.kit ? cell.kit.primary : "transparent" }
        GradientStop { position: 1; color: cell.kit ? Qt.darker(cell.kit.primary, 1.6) : "transparent" }
      }
      Logo {
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
        height: cell.height * 0.62; width: height * 1.5
        source: cell.kit?.logo ?? ""
      }
      // Under the words, whatever the logo.
      Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: Style.space(20)
        color: "#99000000"
      }
      Label {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Style.space(3) }
        text: !cell.game ? "" : !cell.ours ? root.strings.t("matchup").arg(cell.game.away).arg(cell.game.home)
          : root.strings.t(cell.atHome ? "vs" : "at").arg(cell.atHome ? cell.game.away : cell.game.home)
        color: "#FFFFFF"
        font { pixelSize: Style.font.bodySmall; bold: true }
      }
    }
    Label {
      x: Style.space(8); y: Style.space(5)
      text: cell.ms === Month.first(cell.ms) ? Format.date(cell.ms, root.locale, "MMM d")
        : Commons.I18n.formatNumber(new Date(cell.ms).getDate())
      color: cell.kit ? cell.ink : cell.ms === root.today ? Commons.Color.accent : Commons.Color.popups.text
      font { bold: true; underline: cell.ms === root.today }
    }
    // How many more of yours there are.
    Label {
      visible: !cell.past && cell.mine.length > 1
      anchors { right: parent.right; rightMargin: Style.space(8) }
      y: Style.space(5)
      text: "+" + Commons.I18n.formatNumber(cell.mine.length - 1)
      color: cell.ink
      font { pixelSize: Style.font.bodySmall; bold: true }
    }
  }
}
