import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons
import "../data"
import "../data/Bracket.js" as Bracket
import "../data/Playoffs.js" as Playoffs
import "../data/Springs.js" as Springs
import "../data/Teams.js" as Teams
import "../lib/Format.js" as Format
import "../lib/Skins.js" as Skins
import "controls"
import "playoffs"

// The playoffs of any year: the years along the top, the bracket with the Cup in
// the middle, and every game of it along the bottom. It opens on this season's,
// which through the summer is the last one's.
Item {
  id: root

  required property var strings
  required property var feed
  property real room: width * 0.6       // how tall it can be
  signal opened(string id)              // a game, in its panel

  readonly property string locale: Commons.I18n.formatLocale
  readonly property real unit: Math.min(width / 1200, height / 640)
  function px(n) { return Math.round(n * unit) }

  height: Math.min(room, width * 0.62)
  implicitHeight: height

  // ---- Which year, and how far into it ---------------------------------------

  History {
    id: history
    protocols: root.feed.protocols
    current: root.feed.playoffs?.year ?? newest
    begun: root.league.state === "set"
  }
  readonly property var league: Playoffs.bracket(feed.playoffs)
  property int picked: 0
  readonly property int year: picked || history.current
  readonly property var spring: history.spring(year)
  readonly property var games: spring ? Bracket.inOrder(spring) : []
  // How many of its games have been played: all of them, until somebody says.
  property int stopped: -1
  readonly property int count: stopped < 0 ? games.length : Math.min(stopped, games.length)
  readonly property var latest: games[count - 1] ?? null
  // Still to be won, so the bracket is the league's own as of today.
  readonly property bool open: year === history.current && !(spring && Springs.champion(spring))
  readonly property bool guessing: open && ["projected", "filling"].includes(league.state)

  function goTo(year) {
    picked = Util.clamp(year, Springs.FIRST, history.current)
    stopped = -1
    looking = ""
  }
  function stepTo(count) { stopped = count >= games.length ? -1 : Math.max(0, count) }

  // Arrows for the years and the games, and the rest as anywhere.
  function press(event) {
    const key = Util.readingKey(event)
    const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_PageUp]: -10, [Qt.Key_PageDown]: 10 }[key]
    if (by) goTo(year + by)
    else if (key === Qt.Key_Home) goTo(history.current)
    else if (key === Qt.Key_Up) stepTo(count - 1)
    else if (key === Qt.Key_Down) stepTo(count + 1)
    else if (key === Qt.Key_Escape && looking) looking = ""
    else if (key === Qt.Key_Space && games.length) replay.toggle()
    else return false
    return true
  }

  // ---- The bracket -------------------------------------------------------------

  // Where each series goes, and which ones lead to it.
  readonly property var shape: {
    if (!open && !spring) return { from: {}, places: {}, final: "", left: 0, right: 0 }
    const from = open ? Playoffs.FROM : Bracket.feeders(spring.series)
    return Object.assign({ from }, Bracket.layout(open ? Playoffs.SHAPE : spring.series, from))
  }
  readonly property var series: {
    const all = {}
    if (open) {
      Playoffs.LETTERS.forEach(letter => { all[letter] = league.series[letter].map(ofToday) })
      if (stopped < 0) return all
    }
    const at = spring ? Bracket.after(spring, games, count) : {}
    Object.keys(at).forEach(letter => { all[letter] = at[letter].sides.map(ofThen) })
    return all
  }
  function ofToday(side) {
    const { abbrev } = side
    const team = abbrev ? { abbrev, name: Teams.nickname(abbrev), kit: feed.kit(abbrev) } : null
    return Object.assign({}, side, { team })
  }
  function ofThen(side) {
    const { team } = side
    const named = team && Object.assign({}, team, { name: nameIn(team), kit: feed.oldKit(team) })
    return Object.assign({}, side, { team: named })
  }
  // The Canes are what they call themselves.
  function nameIn({ abbrev, name }) { return Teams.find(abbrev) ? Teams.nickname(abbrev) : name }
  readonly property var nobody: ({
    team: null, seed: "", wins: 0, won: false, lost: false, playing: false, locked: false
  })
  readonly property var finalists: series[shape.final] ?? []
  readonly property var champion: finalists.find(side => side.won)?.team ?? null

  function fetchLogos() {
    const winners = Object.values(history.champions)
    const everybody = (spring?.series ?? []).reduce((all, { sides }) => all.concat(sides.map(({ team }) => team)), [])
    feed.wantLogos(everybody.concat(winners).map(({ logo }) => logo)
      .filter((logo, i, all) => all.indexOf(logo) === i))
  }
  onSpringChanged: Qt.callLater(fetchLogos)
  Component.onCompleted: fetchLogos()

  // ---- In whose colors -----------------------------------------------------------

  // The year is dressed as its champion, once there is one: see Menu.
  readonly property var skin: champion?.kit ?? null
  readonly property color accent: Skins.accentOn(skin, Commons.Color)

  // ---- In words --------------------------------------------------------------------

  function teamsOf(letter) { return spring.series.find(one => one.letter === letter).sides.map(({ team }) => team) }
  function dayOf(game) { return Format.date(Date.parse(game.day + "T12:00:00"), locale, "MMMM d") }
  function overtime(count) {
    return !count ? "" : count === 1 ? " " + strings.t("period.ot") : " " + strings.t("period.otN").arg(count)
  }
  // When a goal was: "1st 12:23", "2OT 04:06".
  function timeOf({ period, time }) {
    return (period > 3 ? overtime(period - 3).trim() : strings.t("period." + Math.max(1, period))) + " " + time
  }
  readonly property string caption: {
    if (!latest) return strings.t("playoffs.start")
    const { letter, round, number, game } = latest, [first, second] = teamsOf(letter)
    const score = `${first.abbrev} ${game.score[0]}  ${second.abbrev} ${game.score[1]}${overtime(game.overtimes)}`
    return strings.t("playoffs.game").arg(spring.rounds[round]).arg(number).arg(dayOf(game)).arg(score)
      + (game.venue ? " · " + game.venue : "")
  }
  readonly property string clinched: {
    if (year === 1919 && stopped < 0) return strings.t("playoffs.none")
    if (!champion || !spring) return ""
    const { game, number } = games[games.length - 1], wins = finalists.map(side => side.wins).sort().reverse()
    return strings.t("playoffs.clinched").arg(wins.join("–")).arg(number).arg(dayOf(game)).arg(game.venue)
  }
  // Whoever the league has written down.
  readonly property var people: {
    if (!spring) return []
    const { mvp, clincher, scorer } = spring, all = []
    const kitOf = abbrev => {
      const teams = spring.series.reduce((all, { sides }) => all.concat(sides.map(({ team }) => team)), [])
      const team = teams.find(team => team.abbrev === abbrev)
      return team ? feed.oldKit(team) : feed.kit(abbrev)
    }
    const add = (label, { name, team, photo = "" }, detail) =>
      all.push({ label: strings.t("playoffs." + label), name, photo, kit: kitOf(team), detail })
    if (mvp) add("mvp", mvp, mvp.name === scorer?.name ? points(scorer.points) : mvp.team)
    else if (scorer) add("scorer", scorer, points(scorer.points))
    if (clincher) add("winner", clincher, timeOf(clincher))
    return all
  }
  function points(n) { return strings.tn("playoffs.points", n).arg(Commons.I18n.formatNumber(n)) }

  // ---- On the page --------------------------------------------------------------------

  Timeline {
    id: timeline
    width: parent.width; height: root.px(84)
    unit: root.unit
    strings: root.strings
    first: Springs.FIRST; last: history.current
    year: root.year
    champions: history.champions
    kitOf: root.feed.oldKit
    accent: root.accent
    onPicked: year => root.goTo(year)
  }

  Item {
    id: tree
    y: timeline.height + root.px(10)
    width: parent.width
    readonly property Item below: replay.visible ? replay : about
    height: parent.height - y - (below.visible ? below.height + root.px(10) : 0)

    // The final takes what's left between the others.
    readonly property int columns: root.shape.left + root.shape.right
    // Fewer of them get larger, with their names.
    readonly property bool few: columns < 4
    readonly property real middleW: root.px(few ? 400 : columns > 6 ? 256 : 312)
    readonly property real gap: root.px(few ? 30 : columns > 6 ? 10 : 16)
    readonly property real boxW: Math.min(root.px(240), (width - middleW) / Math.max(1, columns) - gap)
    readonly property real boxH: Math.min(root.px(few ? 100 : 84), height / 4 - root.px(20))
    readonly property real middleX: (width - middleW - columns * (boxW + gap)) / 2 + root.shape.left * (boxW + gap)
    readonly property real above: root.px(16)      // for what the rounds are called
    function xOf(column) {
      return column === 0 ? middleX : column < 0 ? middleX + column * (boxW + gap)
        : middleX + middleW + gap + (column - 1) * (boxW + gap)
    }
    function yOf(y) { return above + y * (height - above) }

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeColor: Util.alpha(Commons.Color.popups.text, 0.4)
        strokeWidth: Math.max(1, 1.5 * root.unit)
        fillColor: "transparent"
        PathSvg { path: tree.connectors() }
      }
    }
    // Out of the side of each box, and over to the one its winner goes to.
    function connectors() {
      const { from, places } = root.shape, lines = []
      Object.keys(places).forEach(to => from[to].filter(Boolean).forEach(earlier => {
        const a = places[earlier], b = places[to], right = b.column > a.column
        const x1 = xOf(a.column) + (right ? boxW : 0), x2 = xOf(b.column) + (right ? 0 : b.column ? boxW : middleW)
        const y1 = yOf(a.y), y2 = b.column ? yOf(b.y) : y1, turn = (right ? x2 - gap / 2 : x2 + gap / 2)
        lines.push(`M${x1} ${y1}H${turn}V${y2}H${x2}`)
      }))
      return lines.join("")
    }

    Repeater {
      model: Object.keys(root.shape.places).filter(letter => letter !== root.shape.final)
      delegate: Matchup {
        required property string modelData
        // Another year's has gone by the time its boxes do.
        readonly property var place: root.shape.places[modelData] ?? { column: 0, y: 0 }
        unit: root.unit
        x: tree.xOf(place.column); y: tree.yOf(place.y) - height / 2
        width: tree.boxW; height: tree.boxH
        sides: root.series[modelData] ?? [root.nobody, root.nobody]
        named: tree.few
        guessing: root.guessing
        lit: root.stopped >= 0 && root.latest?.letter === modelData
        ours: sides.some(({ team }) => team && root.feed.config.teams.includes(team.abbrev))
        accent: root.accent
        onClicked: root.looking = modelData
      }
    }
    // What each round is called, over its highest box.
    Repeater {
      model: {
        const { places } = root.shape, highest = {}
        Object.keys(places).filter(letter => letter !== root.shape.final).forEach(letter => {
          const { column, y } = places[letter]
          if (!(highest[column]?.y <= y)) highest[column] = { column, y, round: root.roundOf(letter) }
        })
        return Object.values(highest)
      }
      delegate: Lettering {
        required property var modelData
        unit: root.unit
        // Out over the gaps, as some are long, but not over the edges.
        readonly property real start: tree.xOf(modelData.column)
        readonly property real over: Math.max(0, Math.min(tree.gap / 2, start, tree.width - start - tree.boxW))
        x: start - over
        y: tree.yOf(modelData.y) - tree.boxH / 2 - height - root.px(4)
        width: tree.boxW + 2 * over
        horizontalAlignment: Text.AlignHCenter
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7
        text: root.nameOf(modelData.round)
        size: 11
        font.bold: true
        muted: true
      }
    }

    Finale {
      visible: root.finalists.length > 0
      x: tree.middleX
      width: tree.middleW; height: parent.height
      unit: root.unit
      strings: root.strings
      feed: root.feed
      title: root.strings.t("playoffs.title").arg(root.year)
      about: root.guessing ? root.strings.t("playoffs.today") : root.nameOf(root.roundOf(root.shape.final))
      sides: root.finalists.length ? root.finalists : [root.nobody, root.nobody]
      clinched: root.clinched
      people: root.people
      guessing: root.guessing
      lit: root.stopped >= 0 && root.latest?.letter === root.shape.final
      accent: root.accent
      onOpened: root.looking = root.shape.final
    }
    // A year without.
    Column {
      anchors.centerIn: parent
      visible: root.finalists.length === 0
      spacing: root.px(10)
      Lettering {
        unit: root.unit
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.year; size: 64; muted: true
      }
      Lettering {
        unit: root.unit
        text: root.league.state === "empty" && root.open ? root.strings.t("playoffs.empty")
          : root.strings.t("playoffs.lockout")
        size: 17
      }
    }
  }
  function roundOf(letter) {
    return (open ? Playoffs.SHAPE : spring?.series ?? []).find(one => one.letter === letter)?.round ?? 0
  }
  function nameOf(round) { return open ? strings.t("round." + (round + 1)) : spring?.rounds[round] ?? "" }

  Replay {
    id: replay
    visible: root.games.length > 0
    anchors.bottom: parent.bottom
    width: parent.width; height: root.px(62)
    unit: root.unit
    strings: root.strings
    spring: root.spring
    games: root.games
    count: root.count
    caption: root.caption
    accent: root.accent
    onPicked: count => root.stepTo(count)
  }
  About {
    id: about
    anchors.bottom: parent.bottom
    visible: !replay.visible && text !== ""
    horizontalAlignment: Text.AlignHCenter
    text: !root.open || root.league.state === "set" ? ""
      : root.strings.t("playoffs." + root.league.state).arg("\u{F033E}")
  }

  // ---- One series --------------------------------------------------------------------------

  property string looking: ""           // its letter
  SeriesCard {
    readonly property var one: root.spring?.series.find(({ letter }) => letter === root.looking) ?? null
    visible: one !== null && root.series[root.looking]?.every(({ team }) => team)
    y: tree.y; width: parent.width; height: tree.height
    unit: root.unit
    strings: root.strings
    feed: root.feed
    title: one ? root.nameOf(one.round) : ""
    games: one?.games ?? []
    sides: visible ? root.series[root.looking] : [root.nobody, root.nobody]
    // From before, the league has little more than the goals.
    whole: root.year > 2010
    accent: root.accent
    dayOf: root.dayOf; timeOf: root.timeOf; overtime: root.overtime
    onClosed: root.looking = ""
    onOpened: id => root.opened(id)
  }
}
