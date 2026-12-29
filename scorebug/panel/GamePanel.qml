import QtQuick
import QtQuick.Controls
import "../../data/Details.js" as Details
import "../../lib"
import "../parts"

// All about the game on the strip, on pages that stay where they are: what to
// expect of it, or how it's going or went, the shots and numbers once it's on, and
// both teams and everybody on them, any time.
DropPanel {
  id: panel

  property bool pinned: false           // stays when the scorebug goes
  property alias mover: grip           // where it is
  readonly property bool sliding: grip.docked     // out from the strip
  property string radio: ""             // whose is on, see Tuner
  property string radioTrouble: ""
  property string bell: ""              // the game's, "on" or "off", or "" for none
  signal bellToggled()
  signal radioOpened()                  // in the browser
  signal radioToggled(string side)
  signal pinToggled()
  signal closed()

  readonly property var details: bug.details
  readonly property bool ahead: bug.nextMode || bug.pregame
  readonly property var icons: ({ game: "\u{F0879}", shots: "\u{F04FE}", stats: "\u{F0128}", teams: "\u{F0849}",
    videos: "\u{F127A}" })
  readonly property var pages: ahead ? ["game", "teams", "videos"]
    : ["game", "shots", "stats", "teams"].concat(bug.ended && bug.videos?.game?.length === 0 ? [] : ["videos"])
  property string picked: ""
  readonly property string page: pages.includes(picked) ? picked : pages[0]
  property int period: 0                // on the shot map, or 0 for all
  property string side: ""              // whose lineup or team page, or "" for our own
  readonly property string sideShown: side || bug.ourSide
  // What's opened over the pages, the last on top: { goal }, { video, title },
  // { story } or { player }.
  property var trail: []
  readonly property var opened: trail[trail.length - 1] ?? null
  function open(what) { trail = trail.concat([what]) }
  function goBack() { trail = trail.slice(0, -1) }
  // For looking them up.
  readonly property string person: shown ? opened?.player ?? "" : ""
  readonly property string club: shown && page === "teams" ? bug[sideShown].abbrev : ""
  property string hinted: ""
  Timer {
    id: rest
    property string player: ""
    interval: 150
    onTriggered: panel.hinted = player
  }
  Connections {
    target: panel.bug
    // Not one the pointer only passes over. It comes to the next before it leaves the last.
    function onPlayerHinted(player, on) {
      if (!on && rest.player !== player) return
      rest.player = on ? player : ""
      rest.restart()
    }
    function onPlayerAsked(player) { if (player) panel.open({ player }) }
    function onTeamAsked(side) { panel.side = side; panel.picked = "teams" }
  }
  // What's playing.
  readonly property string video: !shown || !opened ? "" : opened.video
    ?? (opened.goal && details?.clips[Details.goalKey(opened.goal)]) ?? ""

  onVisibleChanged: if (!visible) { trail = []; picked = side = ""; period = 0 }
  // It was about another game.
  readonly property string gameId: (bug.nextMode ? bug.nextGame.id : bug.shownId) ?? ""
  onGameIdChanged: { trail = []; period = 0 }

  property real back: shown || !sliding ? 0 : 1
  Behavior on back { enabled: panel.sliding; EaseOut {} }
  transform: Translate { y: (panel.bug.low ? 1 : -1) * panel.back * panel.pad }

  width: Math.max(bug.stripItem.width, bug.px(bug.widest))
  bodyH: body.height

  // What's about one team is all in its colors.
  Backdrop {
    readonly property string team: panel.opened
      ? panel.opened.goal?.team ?? (panel.opened.player ? panel.bug.almanac?.player?.team ?? "" : "") : panel.club
    readonly property var one: team ? panel.bug.kitFor(team) : null
    anchors { fill: parent; margins: 1 }
    bug: panel.bug
    away: one ?? panel.bug.away.kit; home: one ?? panel.bug.home.kit
  }

  // The top of it is what to move it by, tabs and all: over them, a press that
  // goes nowhere is still theirs.
  Rectangle {
    width: parent.width; height: body.y + header.height
    topLeftRadius: panel.radius; topRightRadius: panel.radius
    color: Qt.rgba(1, 1, 1, grip.hovered ? 0.08 : 0)
  }

  Column {
    id: body
    x: panel.bug.px(12); y: panel.pad
    width: panel.width - 2 * x
    spacing: panel.bug.px(8)

    Item {
      id: header
      width: parent.width; height: panel.bug.px(34)
      z: 1                              // for what the buttons say
      Mover { id: grip; anchors.fill: parent; card: panel; margin: panel.pad }
      Segments {
        visible: !panel.opened
        // Smaller if the words are long.
        transformOrigin: Item.Left
        scale: Math.min(1, (buttons.x - panel.bug.px(8)) / width)
        bug: panel.bug
        options: panel.pages.map(value =>
          ({ value, label: panel.bug.strings.t("panel." + value), icon: panel.icons[value] }))
        value: panel.page
        onPicked: name => panel.picked = name
      }
      Pill {
        visible: panel.opened !== null
        anchors.verticalCenter: parent.verticalCenter
        bug: panel.bug
        text: "‹  " + panel.bug.strings.t(panel.trail.length > 1 ? "panel.back" : "panel." + panel.page)
        onClicked: panel.goBack()
      }
      Row {
        id: buttons
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        HeaderButton {
          visible: panel.radio !== ""
            || !panel.bug.nextMode && !!(panel.bug.game?.radio?.away || panel.bug.game?.radio?.home)
          icon: "\u{F02CB}"
          name: panel.radio ? "radioOff" : "radio"
          color: panel.radio ? panel.bug.gold : idle
          onClicked: panel.radioToggled("")
        }
        HeaderButton {
          visible: panel.bell !== ""
          icon: panel.bell === "on" ? "\u{F009A}" : "\u{F0A91}"
          name: panel.bell === "on" ? "quiet" : "follow"
          color: panel.bell === "on" ? panel.bug.gold : idle
          onClicked: panel.bellToggled()
        }
        HeaderButton {
          icon: panel.pinned ? "\u{F0403}" : "\u{F0931}"
          name: panel.pinned ? "unpin" : "pin"
          color: panel.pinned ? panel.bug.gold : idle
          onClicked: panel.pinToggled()
        }
        HeaderButton { icon: "\u{F0156}"; name: "close"; onClicked: panel.closed() }
      }
    }
    Row {
      id: stations
      visible: panel.radio !== "" || panel.radioTrouble !== ""
      spacing: panel.bug.px(8)
      Repeater {
        model: ["away", "home"].filter(side => panel.bug.game?.radio?.[side])
        delegate: Pill {
          required property string modelData
          bug: panel.bug
          on: panel.radio === modelData
          text: (on ? "\u{F057E}  " : "") + panel.bug.strings.t("radio.team").arg(panel.bug[modelData].abbrev)
          onClicked: panel.radioToggled(modelData)
        }
      }
      BugText {
        bug: panel.bug
        visible: panel.radioTrouble !== ""
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        text: panel.radioTrouble ? panel.bug.strings.t("radio." + panel.radioTrouble) : ""
        size: 19
        bold: false
        color: "#B0B0B0"
      }
      Pill {
        bug: panel.bug
        visible: panel.radioTrouble !== ""
        text: panel.bug.strings.t("openInBrowser")
        onClicked: panel.radioOpened()
      }
    }
    Flickable {
      id: scroller
      width: parent.width; height: Math.min(contentHeight, content.room)
      contentHeight: content.height
      interactive: contentHeight > height
      clip: interactive
      boundsBehavior: Flickable.StopAtBounds
      ScrollBar.vertical: ScrollMark {
        parent: panel
        x: body.x + body.width; y: body.y + scroller.y
        height: scroller.height
        thickness: panel.bug.px(4); color: "#6A6A6A"
      }
      Loader {
        id: content
        property real room: panel.room - header.height - body.spacing
          - (stations.visible ? stations.height + body.spacing : 0)
        // Nothing to keep up to date while it's closed.
        active: panel.visible
        width: parent.width
        readonly property Component wanted: {
          const { opened } = panel
          return !opened ? panel[panel.page + "Page"] : opened.goal ? goalCard : opened.player ? playerPage
            : opened.story ? storyPage : clipPage
        }
        onLoaded: scroller.contentY = 0
      }
      // The game goes first when they close: what was there stays until it has faded.
      Binding {
        target: content; property: "sourceComponent"
        when: panel.bug.nextMode || panel.bug.game !== null
        value: content.wanted
        restoreMode: Binding.RestoreNone
      }
    }
  }

  component HeaderButton: IconButton { bug: panel.bug }

  readonly property Component gamePage: ahead ? preview : summary
  Component { id: preview; Preview { bug: panel.bug } }
  Component { id: summary; Summary { bug: panel.bug; onOpened: what => panel.open(what) } }
  readonly property Component shotsPage: ShotMap {
    bug: panel.bug
    room: content.room
    only: panel.period
    onPeriodPicked: period => panel.period = period
    onOpened: what => panel.open(what)
  }
  readonly property Component statsPage: Stats { bug: panel.bug }
  readonly property Component videosPage: Videos {
    bug: panel.bug
    room: content.room
    side: panel.sideShown
    onPicked: side => panel.side = side
    onOpened: what => panel.open(what)
  }
  readonly property Component teamsPage: TeamPage {
    bug: panel.bug
    side: panel.sideShown
    lineup: panel.ahead ? bug.almanac?.preview?.lineups?.[side] ?? null : null
    onPicked: side => panel.side = side
    onOpened: what => panel.open(what)
  }
  Component { id: playerPage; PlayerPage { bug: panel.bug } }
  Component { id: storyPage; StoryPage { bug: panel.bug; story: panel.opened.story } }
  Component {
    id: goalCard
    GoalCard {
      bug: panel.bug
      goal: panel.opened.goal
      video: panel.video
      room: content.room
    }
  }
  Component {
    id: clipPage
    Column {
      spacing: panel.bug.px(8)
      Clip { bug: panel.bug; video: panel.opened.video; room: content.room - title.height - parent.spacing }
      BugText { id: title; bug: panel.bug; text: panel.opened.title; size: 22; maxWidth: body.width; color: "#FFFFFF" }
    }
  }
}
