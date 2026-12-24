import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model
import "League.js" as League
import "bugs"

// The broadcast scorebug. It draws whatever `game` holds (a parsed landing
// from Model.parseLanding) or, in "next" mode, the upcoming matchup. It does
// no fetching of its own.
Item {
  id: bug

  property var game: null
  property var nextGame: null
  property string mode: "game"          // "game" or "next"
  property real clockSeconds: 0
  property real ppSeconds: -1
  property real unit: 1                 // 1 = 52px tall
  readonly property real widest: 680    // never wider than this many units
  property real room: 100000            // height it may take, panels and all
  property var strings: null
  property var records: ({})
  property bool trayOpen: false         // the goals-and-penalties list
  property bool clickable: false        // a click on the bug toggles the tray
  signal clicked()

  // The other games: a button on the end of the strip opens a list of small
  // scorebugs. See MiniBug for what an entry holds.
  property var board: []
  property bool listOpen: false
  property bool listAlert: false        // someone scored in a game not shown
  property real now: Date.now()
  property var logoFor: function(abbrev) { return "" }
  property string winText: ""
  signal listClicked()
  signal picked(string id)

  // Along the bottom of the screen: the tab and the lists open upward, out
  // of the top of this item. The strip is always at its origin.
  property bool low: false
  // Free space to either side of the strip, for the lists to stay inside.
  property real leftRoom: 100000
  property real rightRoom: 100000

  // Arranging: dragging the strip moves it, dragging an end resizes it about
  // its middle. factor is against the size it had when the drag began, and
  // moved is how far the pointer has gone since.
  property bool sizing: false
  signal sizingToggled()
  signal resizeBegan()
  signal resized(real factor)
  signal resizeEnded()
  signal moveBegan()
  signal moved(real dx, real dy)
  signal moveEnded()

  // For the window's click mask.
  readonly property Item stripItem: strip
  readonly property Item trayHitItem: panelHit

  readonly property real u: unit
  // The design in use, and how tall it is.
  property string look: "barnburner"
  readonly property var shape: strip.item
  readonly property real h: strip.height
  // A picture of itself: no lists, no clicks.
  property bool still: false
  readonly property bool listHover: listMouse.containsMouse
  // Type and inner heights were drawn for a 72px strip; scale them to fit.
  readonly property real fu: u * 0.74
  readonly property bool nextMode: mode === "next" && !!nextGame
  readonly property string awayAbbrev: nextMode ? nextGame.away : (game ? game.away.abbrev : "")
  readonly property string homeAbbrev: nextMode ? nextGame.home : (game ? game.home.abbrev : "")
  readonly property string awayRecord: records && records[awayAbbrev] ? records[awayAbbrev] : ""
  readonly property string homeRecord: records && records[homeAbbrev] ? records[homeAbbrev] : ""
  readonly property var awayColors: Model.colorsFor(awayAbbrev)
  readonly property var homeColors: Model.colorsFor(homeAbbrev)
  readonly property bool ended: !nextMode && !!game && Model.isFinal(game.state)
  // A shootout in progress: no clock, attempts instead of shots.
  readonly property bool shootout: !nextMode && !!game && Model.isLive(game.state) && game.periodType === "SO"
  readonly property var soAway: game && game.shootout ? game.shootout.away : []
  readonly property var soHome: game && game.shootout ? game.shootout.home : []
  readonly property bool pregame: !nextMode && !!game && !Model.isLive(game.state) && !ended
  readonly property bool intermission: !nextMode && !!game && Model.isLive(game.state) && game.intermission
  readonly property var situation: !nextMode && game && Model.isLive(game.state) && !game.intermission
    ? game.situation : null

  readonly property color dark: "#141414"
  readonly property color paper: "#F2F2F2"
  readonly property color ink: "#111111"
  readonly property color ppColor: "#F2A324"
  readonly property color gold: "#F5C542"

  readonly property bool hasList: board.length > 1
  // The lists need their room, however narrow the strip.
  readonly property real trayW: still ? 0 : Math.max(strip.width, Math.round(620 * u))
  readonly property real listW: Math.max(strip.width, Math.round(440 * u))
  // Down to the end of the strip, or of the tab under it.
  readonly property real foot: !tab.shown || !shape ? h
    : Math.max(h, (low ? h - shape.bodyY : shape.tabY) + tab.height)
  // Centered under the strip, but on the screen.
  function fitX(w) {
    return Math.round(Math.max(strip.x - leftRoom, Math.min(strip.x + strip.width + rightRoom - w, strip.x + (strip.width - w) / 2)))
  }
  function panelY(tall) { return low ? h - foot - tray.gap - tall : foot + tray.gap }

  implicitWidth: Math.max(strip.width, trayW)
  implicitHeight: foot
    + Math.max(tray.visible ? tray.gap + tray.height : 0, list.visible ? tray.gap + list.height : 0)

  readonly property var events: !nextMode && game && Array.isArray(game.events) ? game.events : []

  // The tray's list, newest first. Only replaced when an event actually
  // changes, so a poll doesn't throw away where you've scrolled to.
  property var trayEvents: []
  property string trayKey: ""
  function syncTray() {
    var k = JSON.stringify(events)
    if (k === trayKey) return
    trayKey = k
    trayEvents = events.slice().reverse()
  }
  onEventsChanged: syncTray()
  Component.onCompleted: syncTray()

  function t(key) { return strings ? strings.t(key) : key }

  function periodName() {
    if (!game) return ""
    var key = Model.periodKey(game)
    var p = key === "period.otN" ? t(key).arg(game.period - game.maxRegulation) : t(key)
    return p
  }

  readonly property string periodLabel: {
    if (nextMode) {
      var when = new Date(nextGame.start)
      var loc = Qt.locale(Commons.I18n.formatLocale)
      return when.toLocaleDateString(loc, "ddd MMM d")
    }
    if (!game) return ""
    if (ended) return ""        // FINAL sits in the clock box instead
    if (shootout) return t("shootout")
    if (pregame) return t("pregame")
    return periodName()
  }

  // For designs without room for the long one.
  readonly property string shortPeriod: shootout ? t("period.so")
    : intermission ? t("intermission").arg(periodName()) : periodLabel

  readonly property string clockLabel: {
    if (nextMode) {
      var loc = Qt.locale(Commons.I18n.formatLocale)
      return League.plainSpaces(new Date(nextGame.start).toLocaleTimeString(loc, Locale.ShortFormat))
    }
    if (!game || shootout) return ""
    // FINAL, FINAL/OT, FINAL/2OT in the playoffs, FINAL/SO.
    if (ended)
      return (game.periodType === "OT" || game.periodType === "SO"
        ? t("finalExtra").arg(periodName()) : t("final")).toUpperCase()
    if (pregame) {
      if (!game.start) return ""
      return League.plainSpaces(new Date(game.start).toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), Locale.ShortFormat))
    }
    return Model.mmss(clockSeconds)
  }

  readonly property string tabLabel: {
    var s = situation
    if (!s) return ""
    if (s.kind === "PP")
      return ppSeconds >= 0
        ? t("pp").arg(s.abbrev).arg(Model.mmss(ppSeconds)).arg(s.strength)
        : t("ppNoClock").arg(s.abbrev).arg(s.strength)
    if (s.kind === "EN") return t("en").arg(s.abbrev).arg(s.strength)
    if (s.kind === "DP") return s.strength ? t("dpStrength").arg(s.abbrev).arg(s.strength) : t("dp").arg(s.abbrev)
    return t("strength").arg(s.strength)
  }

  // ---- Win celebration --------------------------------------------------

  property string winSide: ""
  readonly property bool winOn: winAnim.running
  property real winReveal: 0
  property real winPulse: 1
  property bool winPending: false
  // At the final horn of a win. An overtime winner's GOAL! plays out
  // first, then this.
  function celebrateWin(side) {
    winSide = side
    if (goalAnim.running) { winPending = true; return }
    startWin()
  }
  function startWin() {
    winPending = false
    winAnim.restart()
    shine.sweep()
    if (!shape) return
    var mine = winSide === "home" ? shape.homeScore : shape.awayScore
    var other = winSide === "home" ? shape.awayScore : shape.homeScore
    mine.startGlow(90000)
    other.fadeGlow()
  }
  Connections {
    target: goalAnim
    function onRunningChanged() { if (!goalAnim.running && bug.winPending) bug.startWin() }
  }

  // Banners belong to the game they were for.
  readonly property string shownId: nextMode ? "" : (game ? game.id : "")
  onShownIdChanged: { winPending = false; goalAnim.stop(); winAnim.stop(); sweepAnim.stop() }

  // ---- Goal celebration -------------------------------------------------

  property string goalSide: ""
  readonly property bool goalOn: goalAnim.running
  property real goalReveal: 0
  property real goalPulse: 1
  property bool goalBig: false
  function celebrate(side, big, both) {
    goalSide = side
    goalBig = big
    goalAnim.restart()
    if (big) shine.sweep()
    // The scoring side's score keeps a slow gold pulse for a while after.
    // Gold marks the latest goal: the other side's glow fades, unless both
    // scored between the same two polls.
    if (!shape || (side !== "home" && side !== "away")) return
    var mine = side === "home" ? shape.homeScore : shape.awayScore
    var other = side === "home" ? shape.awayScore : shape.homeScore
    mine.startGlow()
    if (both) other.startGlow()
    else other.fadeGlow()
  }

  // ---- The strip --------------------------------------------------------

  // The chosen design. See bugs/Look.qml.
  Loader {
    id: strip
    x: Math.round((bug.width - width) / 2)
    function load() { setSource("bugs/" + League.STYLES[bug.look] + ".qml", { bug: bug }) }
    Component.onCompleted: load()
    onLoaded: { bug.winPending = false; goalAnim.stop(); winAnim.stop(); sweepAnim.stop() }
  }
  onLookChanged: strip.load()

  // A light sweep across the whole strip for a big goal.
  Item {
    id: shine
    x: strip.x; y: strip.y + (bug.shape ? bug.shape.bodyY : 0); width: strip.width; height: bug.shape ? bug.shape.bodyH : 0
    clip: true
    property real pos: -0.3
    function sweep() { sweepAnim.restart() }
    Rectangle {
      width: Math.round(110 * u); height: parent.height * 2
      y: -parent.height / 2
      x: shine.pos * shine.width
      rotation: 18
      opacity: sweepAnim.running ? 0.55 : 0
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: "#00FFFFFF" }
        GradientStop { position: 0.5; color: "#FFFFFFFF" }
        GradientStop { position: 1; color: "#00FFFFFF" }
      }
    }
    NumberAnimation {
      id: sweepAnim
      target: shine; property: "pos"; from: -0.3; to: 1.2
      duration: Style.duration(900); easing.type: Easing.OutCubic
    }
  }

  SequentialAnimation {
    id: winAnim
    NumberAnimation {
      target: bug; property: "winReveal"; from: 0; to: 1
      duration: Style.duration(300); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut
    }
    SequentialAnimation {
      loops: 3
      NumberAnimation { target: bug; property: "winPulse"; from: 1; to: 1.08; duration: Style.duration(420); easing.type: Easing.InOutSine }
      NumberAnimation { target: bug; property: "winPulse"; from: 1.08; to: 1; duration: Style.duration(420); easing.type: Easing.InOutSine }
    }
    PauseAnimation { duration: 6000 }
    NumberAnimation {
      target: bug; property: "winReveal"; from: 1; to: 0
      duration: Style.duration(220); easing.type: Easing.OutCubic
    }
  }

  SequentialAnimation {
    id: goalAnim
    NumberAnimation {
      target: bug; property: "goalReveal"; from: 0; to: 1
      duration: Style.duration(240); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut
    }
    SequentialAnimation {
      loops: bug.goalBig ? 4 : 2
      NumberAnimation { target: bug; property: "goalPulse"; from: 1; to: 1.12; duration: Style.duration(260); easing.type: Easing.OutCubic }
      NumberAnimation { target: bug; property: "goalPulse"; from: 1.12; to: 1; duration: Style.duration(260); easing.type: Easing.OutCubic }
    }
    PauseAnimation { duration: bug.goalBig ? 1400 : 500 }
    NumberAnimation {
      target: bug; property: "goalReveal"; from: 1; to: 0
      duration: Style.duration(160); easing.type: Easing.OutCubic
    }
  }

  // Power play / empty net tab that drops from under the team with the edge.
  Rectangle {
    id: tab
    readonly property var owner: bug
    readonly property bool shown: bug.tabLabel !== ""
    readonly property string side: bug.situation ? bug.situation.side : ""
    property string label: ""
    onShownChanged: if (shown) label = bug.tabLabel
    Connections { target: bug; function onTabLabelChanged() { if (bug.tabLabel !== "") tab.label = bug.tabLabel } }

    z: -1
    readonly property var on: bug.shape
    readonly property real natural: tabText.implicitWidth + Math.round(28 * u)
    readonly property real part: !on ? 0 : side === "home" ? on.homeW : side === "away" ? on.awayW : 0
    width: !on ? 0 : part === 0 ? natural : on.tabGrows ? Math.max(part, Math.min(natural, strip.width)) : part
    height: Math.round(26 * u)
    // Grows in toward the middle.
    x: strip.x + (!on ? 0 : side === "home" ? Math.max(0, on.homeX === on.awayX ? on.homeX : on.homeX + part - width)
      : side === "away" ? on.awayX : Math.round(on.middle - width / 2))
    // How far it's out, 0 to 1. Not its y, which also moves with the strip.
    property real out: shown ? 1 : 0
    y: strip.y + (!on ? 0 : bug.low ? on.bodyY - height * out : on.tabY - height + height * out)
    opacity: shown ? 1 : 0
    color: bug.ppColor
    readonly property real rounding: Math.round(6 * u)
    bottomLeftRadius: bug.low ? 0 : rounding; bottomRightRadius: bottomLeftRadius
    topLeftRadius: bug.low ? rounding : 0; topRightRadius: topLeftRadius
    Behavior on out {
      NumberAnimation { duration: Style.duration(tab.shown ? 200 : 130); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    Behavior on opacity { NumberAnimation { duration: Style.duration(tab.shown ? 160 : 120) } }
    Behavior on x {
      NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    BugText {
      id: tabText
      bug: tab.owner
      anchors.centerIn: parent
      text: tab.label; color: "#1A1A1A"; size: 24
      most: tab.width - Math.round(12 * u)
    }
  }

  // ---- Clicks ---------------------------------------------------------------

  // Over the whole strip, above the goal and win banners.
  MouseArea {
    x: strip.x; y: strip.y; width: strip.width; height: strip.height
    z: 10
    enabled: bug.clickable
    cursorShape: bug.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: bug.clicked()
  }
  MouseArea {
    id: listMouse
    x: strip.x + strip.width - width; y: strip.y; width: bug.shape ? bug.shape.listW : 0; height: strip.height
    z: 11
    enabled: bug.hasList
    visible: bug.hasList
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: bug.listClicked()
  }

  // ---- Resizing ---------------------------------------------------------

  // Only in its own mode, so the edges never get in the way of a click. A
  // right click goes in and out. (Not Super and a drag: Hyprland gives that
  // to the window underneath.)
  MouseArea {
    x: strip.x; y: strip.y; width: strip.width; height: strip.height
    z: 13
    enabled: !bug.still
    acceptedButtons: Qt.RightButton
    onClicked: bug.sizingToggled()
  }
  Item {
    id: grips
    readonly property var owner: bug
    x: strip.x; y: strip.y; width: strip.width; height: strip.height
    z: 12
    visible: bug.sizing
    // Takes every click meant for the strip: a drag moves it, a click is
    // "done".
    MouseArea {
      anchors.fill: parent
      property point from
      property bool dragged: false
      preventStealing: true
      cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
      onPressed: function(mouse) { dragged = false; from = mapToItem(bug.parent, mouse.x, mouse.y) }
      onPositionChanged: function(mouse) {
        if (!pressed) return
        var at = mapToItem(bug.parent, mouse.x, mouse.y)
        var dx = at.x - from.x, dy = at.y - from.y
        if (!dragged && Math.abs(dx) + Math.abs(dy) < 6) return
        if (!dragged) { dragged = true; bug.moveBegan() }
        bug.moved(dx, dy)
      }
      onReleased: if (dragged) bug.moveEnded(); else bug.sizingToggled()
      onCanceled: if (dragged) bug.moveEnded()
    }
    Rectangle {
      anchors.fill: parent
      color: "transparent"
      radius: Math.round(8 * u)
      border.color: bug.gold; border.width: Math.max(1, Math.round(2 * u))
    }
    Repeater {
      model: 2
      delegate: MouseArea {
        id: grip
        required property int index
        readonly property bool atRight: index === 1
        property real from: 0
        // Measured from the strip's middle as it was, which stays put.
        property real pivot: 0
        function reach(mouse) { return Math.abs(mapToItem(bug.parent, mouse.x, mouse.y).x - pivot) }
        x: atRight ? grips.width - width : 0
        width: Math.round(44 * u); height: grips.height
        preventStealing: true
        cursorShape: Qt.SizeHorCursor
        onPressed: function(mouse) { pivot = bug.x + strip.x + strip.width / 2; from = Math.max(1, reach(mouse)); bug.resizeBegan() }
        onPositionChanged: function(mouse) { if (pressed) bug.resized(reach(mouse) / from) }
        onReleased: bug.resizeEnded()
        onCanceled: bug.resizeEnded()
        // A solid end with a grip on it, so it's plain what to take hold of.
        Rectangle {
          x: grip.atRight ? parent.width - width : 0
          width: Math.round(16 * u); height: parent.height
          color: bug.gold
          topLeftRadius: grip.atRight ? 0 : Math.round(8 * u); bottomLeftRadius: topLeftRadius
          topRightRadius: grip.atRight ? Math.round(8 * u) : 0; bottomRightRadius: topRightRadius
          Row {
            anchors.centerIn: parent
            spacing: Math.round(3 * u)
            Repeater {
              model: 2
              delegate: Rectangle { width: Math.max(1, Math.round(2 * u)); height: Math.round(18 * u); color: bug.ink; opacity: 0.6 }
            }
          }
        }
      }
    }
    Rectangle {
      x: bug.fitX(width) - grips.x
      y: bug.low ? -height - Math.round(4 * u) : bug.h + Math.round(4 * u)
      width: hint.width + Math.round(20 * u); height: Math.round(24 * u)
      radius: Math.round(6 * u)
      color: bug.gold
      BugText { id: hint; bug: grips.owner; anchors.centerIn: parent; text: bug.t("resizeHint"); color: bug.ink; size: 19 }
    }
  }

  // Rows a panel has room for on this screen, ten at most.
  function rowsFor(count, row, gap) {
    var free = bug.room - foot - tray.gap - 2 * Math.round(8 * u)
    return Math.min(count, 10, Math.max(2, Math.floor((free + gap) / (row + gap))))
  }

  // The open panel's share of the click mask: nothing while both are closed.
  Item {
    id: panelHit
    readonly property Item panel: list.shown ? list : tray
    readonly property bool open: list.shown || tray.shown
    x: panel.x; y: panel.y
    width: open ? panel.width : 0
    height: open ? panel.height : 0
  }

  // ---- The other games ------------------------------------------------------

  Rectangle {
    id: list
    readonly property bool shown: bug.listOpen && bug.hasList
    visible: opacity > 0
    x: bug.fitX(width)
    width: bug.listW
    height: listRows.height + 2 * Math.round(8 * u)
    y: bug.panelY(height)
    opacity: shown ? 1 : 0
    radius: Math.round(8 * u)
    color: Qt.rgba(0.078, 0.078, 0.078, 0.97)
    Behavior on opacity { NumberAnimation { duration: Style.duration(list.shown ? 180 : 120) } }
    MouseArea { anchors.fill: parent }

    ListView {
      id: listRows
      readonly property int rows: bug.rowsFor(count, Math.round(34 * u), spacing)
      readonly property bool scrolls: count > rows
      x: Math.round(8 * u); y: Math.round(8 * u)
      width: list.width - 2 * x
      height: rows * Math.round(34 * u) + Math.max(0, rows - 1) * spacing
      spacing: Math.round(4 * u)
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      model: bug.board
      delegate: MiniBug {
        required property var modelData
        width: listRows.width - (listRows.scrolls ? Math.round(12 * u) : 0)
        unit: bug.u
        entry: modelData
        strings: bug.strings
        logoFor: bug.logoFor
        now: bug.now
        selected: !bug.nextMode && !!bug.game && bug.game.id === modelData.id
        onClicked: bug.picked(modelData.id)
      }
    }
    ScrollMark { view: listRows; visible: listRows.scrolls }
  }

  // ---- Event tray: goals and power-play penalties, both teams -----------

  Rectangle {
    id: tray
    readonly property var owner: bug
    readonly property bool shown: bug.trayOpen && !bug.nextMode && !!bug.game
    readonly property real gap: Math.round(6 * u)
    readonly property real pad: Math.round(12 * u)
    visible: opacity > 0
    x: bug.fitX(width)
    width: bug.trayW
    height: trayList.height + 2 * Math.round(8 * u)
    // Opens at the top: the newest events.
    onShownChanged: if (shown) trayList.positionViewAtBeginning()
    // Slides out from the strip.
    property real back: shown ? 0 : 1
    y: bug.panelY(height) + (bug.low ? 1 : -1) * back * Math.round(8 * u)
    opacity: shown ? 1 : 0
    radius: Math.round(8 * u)
    color: Qt.rgba(0.078, 0.078, 0.078, 0.97)
    Behavior on opacity { NumberAnimation { duration: Style.duration(tray.shown ? 180 : 120) } }
    Behavior on back {
      NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }

    // Clicking the list closes it too.
    MouseArea {
      anchors.fill: parent
      enabled: tray.shown && bug.clickable
      cursorShape: Qt.PointingHandCursor
      onClicked: bug.clicked()
    }

    // Ten rows tall at most, fewer on a small screen; the mouse wheel scrolls the rest.
    ListView {
      id: trayList
      readonly property real rowH: Math.round(26 * u)
      readonly property int rows: bug.rowsFor(count, rowH, spacing)
      readonly property bool scrolls: count > rows
      x: tray.pad; y: Math.round(8 * u)
      width: tray.width - 2 * tray.pad
      height: rows === 0 ? rowH : rows * rowH + (rows - 1) * spacing
      spacing: Math.round(2 * u)
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      model: bug.trayEvents
      delegate: EventRow {
        required property var modelData
        required property int index
        ev: modelData
        latest: index === 0
        // Room for the scroll indicator when there is one.
        width: trayList.width - (trayList.scrolls ? Math.round(12 * u) : 0)
      }
    }
    BugText {
      bug: tray.owner
      visible: bug.events.length === 0
      x: tray.pad; y: Math.round(8 * u)
      height: trayList.rowH
      verticalAlignment: Text.AlignVCenter
      text: bug.t("noEvents"); color: "#9A9A9A"; size: 20; bold: false
    }
    ScrollMark { view: trayList; visible: trayList.scrolls }
  }

  // ---- Pieces -----------------------------------------------------------

  // Where in a panel's list this is.
  component ScrollMark: Rectangle {
    required property ListView view
    x: view.x + view.width - width
    y: view.y + view.visibleArea.yPosition * view.height
    width: Math.max(2, Math.round(4 * bug.u))
    height: view.visibleArea.heightRatio * view.height
    radius: width / 2
    color: "#6A6A6A"
  }

  // One line of the tray, as a borderless table:
  //   Period  Time  Team  #  Player  Event  Min
  // Fixed column widths so every row lines up; numbers right-aligned.
  component EventRow: Item {
    id: row
    property var ev: ({})
    property bool latest: false          // the newest event: a light band behind it
    readonly property bool isGoal: ev.kind === "goal"
    readonly property var colors: Model.colorsFor(ev.team)
    readonly property real gap: Math.round(8 * bug.u)
    height: Math.round(26 * bug.u)

    MouseArea {
      anchors.fill: parent
      enabled: bug.clickable
      cursorShape: Qt.PointingHandCursor
      onClicked: bug.clicked()
    }

    Rectangle {
      anchors.fill: parent
      visible: row.latest
      radius: Math.round(4 * bug.u)
      color: Qt.rgba(1, 1, 1, 0.11)
      border.color: "#FFFFFF"
      border.width: 1
    }

    function periodLabel() {
      var key = Model.periodKey(ev)
      return key === "period.otN" ? bug.t(key).arg(ev.period - ev.maxRegulation) : bug.t(key)
    }

    Row {
      // Inset so the newest row's band has room around its text.
      anchors.fill: parent
      anchors.leftMargin: Math.round(6 * bug.u)
      anchors.rightMargin: Math.round(6 * bug.u)
      spacing: row.gap

      Cell { width: Math.round(34 * bug.u); text: row.periodLabel(); color: "#9A9A9A" }
      Cell {
        width: Math.round(46 * bug.u); horizontalAlignment: Text.AlignRight
        text: String(row.ev.time || "").replace(/^0/, ""); color: "#9A9A9A"
      }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(42 * bug.u); height: Math.round(19 * bug.u)
        radius: Math.round(3 * bug.u)
        color: row.colors.p
        border.color: Qt.lighter(row.colors.p, 1.6)
        border.width: Model.luminance(String(row.colors.p)) < 0.03 ? 1 : 0
        BugText { bug: tray.owner; anchors.centerIn: parent; text: row.ev.team || ""; color: Model.textOn(String(row.colors.p)); size: 17 }
      }
      Cell {
        width: Math.round(34 * bug.u); horizontalAlignment: Text.AlignRight
        text: row.ev.number ? "#" + row.ev.number : ""; color: "#9A9A9A"
      }
      Cell { width: Math.round(104 * bug.u); text: row.ev.who || ""; color: "#FFFFFF"; bold: true }
      Cell {
        width: parent.width - x - row.gap - minCell.width
        text: row.ev.what || ""
        color: row.isGoal ? bug.gold : "#D8D8D8"; bold: row.isGoal
      }
      // Penalty length as an outlined amber pill: 2 MIN, 4 MIN, 5 MAJ.
      Item {
        id: minCell
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(58 * bug.u); height: Math.round(19 * bug.u)
        Rectangle {
          visible: !row.isGoal
          anchors.right: parent.right
          width: Math.max(Math.round(56 * bug.u), pillText.width + Math.round(12 * bug.u))
          height: parent.height
          radius: Math.round(3 * bug.u)
          color: "transparent"
          border.color: bug.ppColor
          border.width: Math.max(1, Math.round(1.5 * bug.u))
          BugText {
            id: pillText
            bug: tray.owner
            anchors.centerIn: parent
            text: (row.ev.mins || "") + " " + (row.ev.tag || "MIN")
            color: bug.ppColor; size: 16
          }
        }
      }
    }
  }

  // A table cell: BugText's font, one size, elided if it runs long.
  component Cell: Text {
    property bool bold: false
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font.family: Style.font.family
    font.pixelSize: Math.round(20 * bug.fu)
    font.weight: bold ? Font.DemiBold : Font.Normal
    font.features: { "tnum": 1 }
    renderType: Text.QtRendering
  }
}
