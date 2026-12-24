import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model
import "League.js" as League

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

  // Resize mode: dragging an end resizes it, about its middle. factor is
  // against the size it had when the drag began.
  property bool sizing: false
  signal sizingToggled()
  signal resizeBegan()
  signal resized(real factor)
  signal resizeEnded()

  // For the window's click mask.
  readonly property Item stripItem: strip
  readonly property Item trayHitItem: panelHit

  readonly property real u: unit
  readonly property real h: Math.round(52 * u)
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
  // The strip ends in the button when there is one, else in the home logo.
  readonly property real endRadius: hasList ? 0 : Math.round(8 * u)

  implicitWidth: strip.width
  implicitHeight: h + (tab.shown ? tab.height : 0)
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
    var mine = winSide === "home" ? homeScore : awayScore
    var other = winSide === "home" ? awayScore : homeScore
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
  property bool goalBig: false
  function celebrate(side, big, both) {
    goalSide = side
    goalBig = big
    goalAnim.restart()
    if (big) shine.sweep()
    // The scoring side's score keeps a slow gold pulse for a while after.
    // Gold marks the latest goal: the other side's glow fades, unless both
    // scored between the same two polls.
    var mine = side === "home" ? homeScore : (side === "away" ? awayScore : null)
    var other = side === "home" ? awayScore : (side === "away" ? homeScore : null)
    if (!mine) return
    mine.startGlow()
    if (both) other.startGlow()
    else other.fadeGlow()
  }

  // ---- The strip --------------------------------------------------------

  Row {
    id: strip
    height: bug.h
    spacing: 0

    // Away logo
    Rectangle {
      id: awayLogoBox
      width: Math.round(bug.h * 1.3); height: bug.h
      clip: true
      topLeftRadius: Math.round(8 * u); bottomLeftRadius: Math.round(8 * u)
      color: Qt.darker(bug.awayColors.p, 1.45)
      TeamLogo { anchors.centerIn: parent; abbrev: bug.awayAbbrev }
    }
    // Away name
    Rectangle {
      id: awayName
      width: Math.round(118 * u); height: bug.h
      color: bug.awayColors.p
      TeamName { anchors.centerIn: parent; abbrev: bug.awayAbbrev; record: bug.awayRecord; fill: bug.awayColors.p }
    }
    // Away score
    ScoreBox {
      id: awayScore
      side: "away"
      visible: !bug.nextMode
      value: bug.game ? bug.game.away.score : 0
      gameId: bug.game ? bug.game.id : ""
      accent: bug.awayColors.a
      flashing: goalAnim.running && bug.goalSide === "away"
    }
    // Center: period and clock on top, shots underneath. In "next" mode it
    // holds the date and the puck-drop time.
    Rectangle {
      id: centerSeg
      width: Math.max(Math.round(124 * u), centerCol.width + Math.round(20 * u))
      height: bug.h
      color: bug.dark
      Behavior on width {
        NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }
      Column {
        id: centerCol
        anchors.centerIn: parent
        spacing: Math.round(3 * u)
        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: Math.round(6 * u)
          BugText {
            id: periodText
            visible: text !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: bug.periodLabel; color: "#FFFFFF"; size: 27
          }
          Rectangle {
            id: clockBox
            visible: bug.clockLabel !== ""
            anchors.verticalCenter: parent.verticalCenter
            // Sized for "00:00" so the box doesn't twitch as digits change.
            width: Math.max(clockText.width, clockMetrics.width) + Math.round(14 * u)
            height: Math.round(22 * u)
            radius: Math.round(3 * u)
            color: bug.paper
            TextMetrics { id: clockMetrics; font: clockText.font; text: "00:00" }
            // Centered on the ink of the digits, not the line box: the line
            // box leaves room for descenders, which sat the time high.
            BugText {
              id: clockText
              anchors.horizontalCenter: parent.horizontalCenter
              y: Math.round(parent.height / 2 - baselineOffset
                - (clockMetrics.tightBoundingRect.y + clockMetrics.tightBoundingRect.height / 2))
              text: bug.clockLabel; color: bug.ink; size: 27
            }
          }
        }
        // Same height as the shot tabs, so the top line doesn't move.
        Item {
          visible: bug.intermission
          anchors.horizontalCenter: parent.horizontalCenter
          width: intText.width; height: Math.round(19 * u)
          BugText {
            id: intText
            anchors.centerIn: parent
            text: bug.t("intermissionLong"); color: "#E8E8E8"; size: 17
            font.letterSpacing: Math.round(1.5 * u)
          }
        }
        // Shootout: one dot per attempt, gold for a goal; the first three
        // rounds show as dim slots until they're taken.
        Row {
          visible: bug.shootout
          anchors.horizontalCenter: parent.horizontalCenter
          height: Math.round(19 * u)
          spacing: Math.round(10 * u)
          SoDots { anchors.verticalCenter: parent.verticalCenter; attempts: bug.soAway }
          SoDots { anchors.verticalCenter: parent.verticalCenter; attempts: bug.soHome }
        }
        Row {
          visible: !bug.nextMode && !bug.intermission && !bug.shootout
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: Math.round(5 * u)
          ShotTab { value: bug.game ? bug.game.away.sog : 0; fill: bug.awayColors.a }
          BugText {
            anchors.verticalCenter: parent.verticalCenter
            text: bug.t("shots"); color: "#BDBDBD"; size: 13; bold: false
          }
          ShotTab { value: bug.game ? bug.game.home.sog : 0; fill: bug.homeColors.a }
        }
      }
    }
    ScoreBox {
      id: homeScore
      side: "home"
      visible: !bug.nextMode
      value: bug.game ? bug.game.home.score : 0
      gameId: bug.game ? bug.game.id : ""
      accent: bug.homeColors.a
      flashing: goalAnim.running && bug.goalSide === "home"
    }
    Rectangle {
      id: homeName
      width: Math.round(118 * u); height: bug.h
      color: bug.homeColors.p
      TeamName { anchors.centerIn: parent; abbrev: bug.homeAbbrev; record: bug.homeRecord; fill: bug.homeColors.p }
    }
    Rectangle {
      id: homeLogoBox
      width: Math.round(bug.h * 1.3); height: bug.h
      clip: true
      topRightRadius: bug.endRadius; bottomRightRadius: bug.endRadius
      color: Qt.darker(bug.homeColors.p, 1.45)
      TeamLogo { anchors.centerIn: parent; abbrev: bug.homeAbbrev }
    }
    // The other games
    Rectangle {
      id: listButton
      visible: bug.hasList
      width: Math.round(40 * u); height: bug.h
      topRightRadius: Math.round(8 * u); bottomRightRadius: Math.round(8 * u)
      color: listMouse.containsMouse || bug.listOpen ? "#2C2C2C" : bug.dark
      Column {
        anchors.centerIn: parent
        spacing: 0
        BugText {
          anchors.horizontalCenter: parent.horizontalCenter
          text: String(bug.board.length); size: 24
          color: bug.listAlert ? bug.gold : "#FFFFFF"
        }
        BugText {
          anchors.horizontalCenter: parent.horizontalCenter
          text: bug.listOpen ? "\u{F0143}" : "\u{F0140}"; size: 24
          color: bug.listAlert ? bug.gold : "#BDBDBD"
        }
      }
      SequentialAnimation on opacity {
        running: bug.listAlert && bug.hasList
        loops: 6
        alwaysRunToEnd: true
        NumberAnimation { to: 0.45; duration: Style.duration(280); easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: Style.duration(280); easing.type: Easing.InOutSine }
      }
    }
  }

  // A light sweep across the whole strip for a big goal.
  Item {
    id: shine
    x: strip.x; y: strip.y; width: strip.width; height: strip.height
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

  // GOAL! covering the scoring team's logo and name.
  Item {
    id: goalCover
    readonly property bool homeSide: bug.goalSide === "home"
    x: homeSide ? homeName.x : awayLogoBox.x
    width: homeSide ? homeName.width + homeLogoBox.width : awayLogoBox.width + awayName.width
    height: bug.h
    clip: true
    visible: goalAnim.running
    property real reveal: 0
    property real pulse: 1
    Rectangle {
      width: parent.width; height: parent.height
      x: (goalCover.homeSide ? -1 : 1) * (1 - goalCover.reveal) * width
      color: bug.goalSide === "home" ? bug.homeColors.a : bug.awayColors.a
      topLeftRadius: goalCover.homeSide ? 0 : Math.round(8 * u)
      bottomLeftRadius: topLeftRadius
      topRightRadius: goalCover.homeSide ? bug.endRadius : 0
      bottomRightRadius: topRightRadius
      Rectangle {
        anchors.fill: parent
        anchors.margins: Math.round(4 * u)
        color: "transparent"
        border.color: "#FFFFFF"; border.width: Math.max(2, Math.round(3 * u))
        radius: Math.round(3 * u)
        opacity: 0.85
      }
      BugText {
        anchors.centerIn: parent
        text: bug.t("goal")
        color: Model.textOn(bug.goalSide === "home" ? bug.homeColors.a : bug.awayColors.a)
        size: 46
        scale: goalCover.pulse
      }
    }
  }

  // The win banner over the winner's logo and name: its color, a gold frame.
  Item {
    id: winCover
    readonly property bool homeSide: bug.winSide === "home"
    readonly property color fill: homeSide ? bug.homeColors.p : bug.awayColors.p
    x: homeSide ? homeName.x : awayLogoBox.x
    width: homeSide ? homeName.width + homeLogoBox.width : awayLogoBox.width + awayName.width
    height: bug.h
    clip: true
    visible: winAnim.running
    property real reveal: 0
    property real pulse: 1
    Rectangle {
      width: parent.width; height: parent.height
      x: (winCover.homeSide ? -1 : 1) * (1 - winCover.reveal) * width
      color: winCover.fill
      topLeftRadius: winCover.homeSide ? 0 : Math.round(8 * u)
      bottomLeftRadius: topLeftRadius
      topRightRadius: winCover.homeSide ? bug.endRadius : 0
      bottomRightRadius: topRightRadius
      Rectangle {
        anchors.fill: parent
        anchors.margins: Math.round(4 * u)
        color: "transparent"
        border.color: bug.gold; border.width: Math.max(2, Math.round(3 * u))
        radius: Math.round(3 * u)
      }
      BugText {
        id: winText
        anchors.centerIn: parent
        text: bug.winText
        color: Model.textOn(String(winCover.fill))
        size: 40
        scale: Math.min(1, (parent.width - Math.round(26 * u)) / Math.max(1, implicitWidth)) * winCover.pulse
      }
    }
  }

  SequentialAnimation {
    id: winAnim
    NumberAnimation {
      target: winCover; property: "reveal"; from: 0; to: 1
      duration: Style.duration(300); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut
    }
    SequentialAnimation {
      loops: 3
      NumberAnimation { target: winCover; property: "pulse"; from: 1; to: 1.08; duration: Style.duration(420); easing.type: Easing.InOutSine }
      NumberAnimation { target: winCover; property: "pulse"; from: 1.08; to: 1; duration: Style.duration(420); easing.type: Easing.InOutSine }
    }
    PauseAnimation { duration: 6000 }
    NumberAnimation {
      target: winCover; property: "reveal"; from: 1; to: 0
      duration: Style.duration(220); easing.type: Easing.OutCubic
    }
  }

  SequentialAnimation {
    id: goalAnim
    NumberAnimation {
      target: goalCover; property: "reveal"; from: 0; to: 1
      duration: Style.duration(240); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut
    }
    SequentialAnimation {
      loops: bug.goalBig ? 4 : 2
      NumberAnimation { target: goalCover; property: "pulse"; from: 1; to: 1.12; duration: Style.duration(260); easing.type: Easing.OutCubic }
      NumberAnimation { target: goalCover; property: "pulse"; from: 1.12; to: 1; duration: Style.duration(260); easing.type: Easing.OutCubic }
    }
    PauseAnimation { duration: bug.goalBig ? 1400 : 500 }
    NumberAnimation {
      target: goalCover; property: "reveal"; from: 1; to: 0
      duration: Style.duration(160); easing.type: Easing.OutCubic
    }
  }

  // Power play / empty net tab that drops from under the team with the edge.
  Rectangle {
    id: tab
    readonly property bool shown: bug.tabLabel !== ""
    readonly property string side: bug.situation ? bug.situation.side : ""
    property string label: ""
    onShownChanged: if (shown) label = bug.tabLabel
    Connections { target: bug; function onTabLabelChanged() { if (bug.tabLabel !== "") tab.label = bug.tabLabel } }

    z: -1
    width: side === "home" ? homeName.width + homeLogoBox.width
      : side === "away" ? awayLogoBox.width + awayName.width
      : tabText.implicitWidth + Math.round(28 * u)
    height: Math.round(26 * u)
    x: side === "home" ? homeName.x
      : side === "away" ? awayLogoBox.x
      : Math.round(centerSeg.x + (centerSeg.width - width) / 2)
    y: shown ? bug.h : bug.h - height
    opacity: shown ? 1 : 0
    color: bug.ppColor
    bottomLeftRadius: Math.round(6 * u); bottomRightRadius: Math.round(6 * u)
    Behavior on y {
      NumberAnimation { duration: Style.duration(tab.shown ? 200 : 130); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    Behavior on opacity { NumberAnimation { duration: Style.duration(tab.shown ? 160 : 120) } }
    Behavior on x {
      NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    BugText {
      id: tabText
      anchors.centerIn: parent
      text: tab.label; color: "#1A1A1A"; size: 24
      // Shrink rather than spill past the team block.
      scale: Math.min(1, (tab.width - Math.round(12 * u)) / Math.max(1, implicitWidth))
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
    x: listButton.x; y: strip.y; width: listButton.width; height: strip.height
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
    acceptedButtons: Qt.RightButton
    onClicked: bug.sizingToggled()
  }
  Item {
    id: grips
    x: strip.x; y: strip.y; width: strip.width; height: strip.height
    z: 12
    visible: bug.sizing
    // Takes every click meant for the strip. One in the middle is "done".
    MouseArea { anchors.fill: parent; onClicked: bug.sizingToggled() }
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
        // Measured from the middle of the window, which stays put.
        function reach(mouse) { return Math.abs(mapToItem(bug.parent, mouse.x, mouse.y).x - bug.parent.width / 2) }
        x: atRight ? grips.width - width : 0
        width: Math.round(44 * u); height: grips.height
        preventStealing: true
        cursorShape: Qt.SizeHorCursor
        onPressed: function(mouse) { from = Math.max(1, reach(mouse)); bug.resizeBegan() }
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
      anchors.horizontalCenter: parent.horizontalCenter
      y: bug.h + Math.round(4 * u)
      width: hint.width + Math.round(20 * u); height: Math.round(24 * u)
      radius: Math.round(6 * u)
      color: bug.gold
      BugText { id: hint; anchors.centerIn: parent; text: bug.t("resizeHint"); color: bug.ink; size: 19 }
    }
  }

  // Rows a panel has room for on this screen, ten at most.
  function rowsFor(count, row, gap) {
    var free = bug.room - h - (tab.shown ? tab.height : 0) - tray.gap - 2 * Math.round(8 * u)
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
    width: strip.width
    height: listRows.height + 2 * Math.round(8 * u)
    y: tray.y + (tray.shown === shown ? 0 : shown ? Math.round(8 * u) : 0)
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
    readonly property bool shown: bug.trayOpen && !bug.nextMode && !!bug.game
    readonly property real gap: Math.round(6 * u)
    readonly property real pad: Math.round(12 * u)
    visible: opacity > 0
    width: strip.width
    height: trayList.height + 2 * Math.round(8 * u)
    // Opens at the top: the newest events.
    onShownChanged: if (shown) trayList.positionViewAtBeginning()
    y: bug.h + (tab.shown ? tab.height : 0) + gap + (shown ? 0 : -Math.round(8 * u))
    opacity: shown ? 1 : 0
    radius: Math.round(8 * u)
    color: Qt.rgba(0.078, 0.078, 0.078, 0.97)
    Behavior on opacity { NumberAnimation { duration: Style.duration(tray.shown ? 180 : 120) } }
    Behavior on y {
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
        BugText { anchors.centerIn: parent; text: row.ev.team || ""; color: Model.textOn(String(row.colors.p)); size: 17 }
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

  component BugText: Text {
    property real size: 40
    property bool bold: true
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: Math.round(size * bug.fu)
    font.weight: bold ? Font.DemiBold : Font.Normal
    font.features: { "tnum": 1 }
    renderType: Text.QtRendering
  }

  // NHL logo SVGs are 960x640 with the mark padded in the middle: draw the
  // whole 3:2 canvas as tall as the strip so the mark itself fills the box,
  // and rasterize at the window's pixel density (x2) so edges stay crisp.
  component TeamLogo: Image {
    property string abbrev: ""
    height: bug.h * 0.98
    width: Math.round(height * 1.5)
    sourceSize.width: Math.round(width * 2)
    sourceSize.height: Math.round(height * 2)
    mipmap: true
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    cache: true
    smooth: true
    source: bug.logoFor(abbrev)
    opacity: status === Image.Ready ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(180) } }
  }

  // Abbreviation with the season record (W-L-OT) tucked underneath.
  component TeamName: Column {
    property string abbrev: ""
    property string record: ""
    property color fill: "#333333"
    spacing: Math.round(-3 * bug.u)
    BugText {
      anchors.horizontalCenter: parent.horizontalCenter
      text: parent.abbrev
      color: Model.textOn(String(parent.fill))
      size: parent.record ? 38 : 44
    }
    BugText {
      visible: parent.record !== ""
      anchors.horizontalCenter: parent.horizontalCenter
      text: parent.record
      color: Model.textOn(String(parent.fill))
      opacity: 0.85
      size: 17
      bold: false
    }
  }

  component SoDots: Row {
    property var attempts: []
    spacing: Math.round(4 * bug.u)
    Repeater {
      // At least the three regulation rounds; the latest five after that.
      model: Math.min(5, Math.max(3, attempts.length))
      delegate: Rectangle {
        required property int index
        readonly property int at: Math.max(0, attempts.length - Math.min(5, Math.max(3, attempts.length))) + index
        readonly property bool taken: at < attempts.length
        readonly property bool scored: taken && attempts[at] === true
        width: Math.round(11 * bug.u); height: width; radius: width / 2
        color: scored ? bug.gold : "transparent"
        border.width: scored ? 0 : Math.max(1, Math.round(1.5 * bug.u))
        border.color: taken ? "#BDBDBD" : "#555555"
      }
    }
  }

  component ShotTab: Rectangle {
    property int value: 0
    property color fill: "#CE1126"
    width: Math.max(Math.round(28 * bug.u), shotText.width + Math.round(8 * bug.u))
    height: Math.round(19 * bug.u)
    radius: Math.round(3 * bug.u)
    color: fill
    border.color: Qt.lighter(fill, 1.6)
    border.width: Model.luminance(String(fill)) < 0.03 ? 1 : 0
    BugText { id: shotText; anchors.centerIn: parent; text: String(parent.value); color: Model.textOn(String(parent.fill)); size: 21 }
  }

  component ScoreBox: Rectangle {
    id: box
    property int value: 0
    property string gameId: ""
    property string side: ""
    property color accent: "#CE1126"
    property bool flashing: false
    property int shown: 0
    property int previous: 0
    property real roll: 1
    width: Math.round(62 * bug.u); height: bug.h
    clip: true
    // 0 = paper white, 1 = gold.
    property real glow: 0
    color: flashing && flashTick.on ? accent
      : Qt.rgba(bug.paper.r + (bug.gold.r - bug.paper.r) * glow,
                bug.paper.g + (bug.gold.g - bug.paper.g) * glow,
                bug.paper.b + (bug.gold.b - bug.paper.b) * glow, 1)

    function startGlow(ms) {
      glowFade.stop()
      glowEnd.interval = ms || 30000
      glowPulse.restart()
      glowEnd.restart()
    }
    function fadeGlow() {
      if (!glowPulse.running && glow === 0) return
      glowPulse.stop(); glowEnd.stop()
      glowFade.start()
    }
    function stopGlow() {
      glowPulse.stop(); glowEnd.stop(); glowFade.stop()
      glow = 0
    }
    SequentialAnimation {
      id: glowPulse
      loops: Animation.Infinite
      NumberAnimation { target: box; property: "glow"; to: 1; duration: Style.duration(1200); easing.type: Easing.InOutSine }
      NumberAnimation { target: box; property: "glow"; to: 0.2; duration: Style.duration(1200); easing.type: Easing.InOutSine }
    }
    Timer {
      id: glowEnd
      interval: 30000
      onTriggered: { glowPulse.stop(); glowFade.start() }
    }
    NumberAnimation { id: glowFade; target: box; property: "glow"; to: 0; duration: Style.duration(900); easing.type: Easing.OutCubic }

    // Another game on the strip isn't a goal. Which of gameId and value
    // updates first isn't fixed, so go by the game itself.
    property string lastGame: ""
    function settle() {
      if (!bug.game || bug.game.id === lastGame) return false
      lastGame = bug.game.id
      stopGlow()
      rollAnim.stop()
      shown = bug.game[side].score
      roll = 1
      return true
    }
    onGameIdChanged: settle()
    onValueChanged: {
      if (settle()) return
      // A goal taken back on review: drop its glow.
      if (value < shown) fadeGlow()
      if (value === shown) return
      previous = shown
      shown = value
      rollAnim.restart()
    }
    Component.onCompleted: settle()

    Timer {
      id: flashTick
      property bool on: false
      interval: 260; repeat: true
      running: box.flashing
      onRunningChanged: on = running
      onTriggered: on = !on
    }

    BugText {
      anchors.horizontalCenter: parent.horizontalCenter
      y: (box.height - height) / 2 - box.roll * box.height
      visible: box.roll < 1
      text: String(box.previous); color: bug.ink; size: 50
    }
    BugText {
      anchors.horizontalCenter: parent.horizontalCenter
      y: (box.height - height) / 2 + (1 - box.roll) * box.height
      text: String(box.shown)
      color: box.flashing && flashTick.on ? Model.textOn(String(box.accent)) : bug.ink
      size: 50
    }
    NumberAnimation {
      id: rollAnim
      target: box; property: "roll"; from: 0; to: 1
      duration: Style.duration(260); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut
    }
  }
}
