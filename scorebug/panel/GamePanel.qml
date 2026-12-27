import QtQuick
import "../../lib"
import "../parts"

// All about the game on the strip: what to expect before it, the goals, shots
// and numbers during it, and the stars and highlights after.
DropPanel {
  id: panel

  property bool pinned: false           // stays when the scorebug goes
  property bool sliding: true           // out from the strip
  signal pinToggled()
  signal closed()
  signal moveStarted()
  signal moved(real dx, real dy)        // since the start
  signal moveEnded()

  readonly property var details: bug.details
  readonly property var pages: bug.nextMode || bug.pregame ? ["preview"]
    : (bug.ended ? ["recap"] : []).concat(["goals", "shots", "stats"])
  property string picked: ""
  readonly property string page: pages.includes(picked) ? picked : pages[0]
  property int period: 0                // on the shot map, or 0 for all
  // Over the pages: { goal } or { video, title }.
  property var opened: null
  function open(what) { opened = what }

  onVisibleChanged: if (!visible) { opened = null; picked = ""; period = 0 }
  // It was about another game.
  readonly property string gameId: bug.nextMode ? "" : bug.shownId
  onGameIdChanged: { opened = null; period = 0 }

  property real back: shown || !sliding ? 0 : 1
  Behavior on back { enabled: panel.sliding; EaseOut {} }
  transform: Translate { y: (panel.bug.low ? 1 : -1) * panel.back * panel.pad }

  width: Math.max(bug.stripItem.width, bug.px(bug.widest))
  bodyH: body.height

  // Anywhere there's nothing to click.
  DragArea {
    anchors.fill: parent
    frame: panel.parent
    onStarted: panel.moveStarted()
    onMoved: (dx, dy) => panel.moved(dx, dy)
    onEnded: panel.moveEnded()
  }

  Column {
    id: body
    x: panel.bug.px(12); y: panel.pad
    width: panel.width - 2 * x
    spacing: panel.bug.px(8)

    Item {
      id: header
      width: parent.width; height: panel.bug.px(30)
      Tabs {
        visible: !panel.opened
        bug: panel.bug
        names: panel.pages
        value: panel.page
        onPicked: name => panel.picked = name
      }
      Pill {
        visible: panel.opened !== null
        bug: panel.bug
        text: "‹  " + (panel.opened?.title ?? panel.bug.strings.t("panel.goals"))
        onClicked: panel.opened = null
      }
      Row {
        anchors.right: parent.right
        HeaderButton {
          icon: panel.pinned ? "\u{F0403}" : "\u{F0931}"
          color: panel.pinned ? panel.bug.gold : idle
          onClicked: panel.pinToggled()
        }
        HeaderButton { icon: "\u{F0156}"; onClicked: panel.closed() }
      }
    }
    // Only the long pages of a very large scorebug ever have to scroll.
    Flickable {
      width: parent.width; height: Math.min(contentHeight, content.room)
      contentHeight: content.height
      interactive: contentHeight > height
      clip: interactive
      boundsBehavior: Flickable.StopAtBounds
      Loader {
        id: content
        property real room: panel.room - header.height - body.spacing
        // Nothing to keep up to date while it's closed.
        active: panel.visible
        width: parent.width
        sourceComponent: !panel.opened ? panel[panel.page + "Page"] : panel.opened.goal ? goalCard : clipPage
      }
    }
  }

  component HeaderButton: BugText {
    id: button
    property alias icon: button.text
    readonly property color idle: mouse.containsMouse ? "#FFFFFF" : "#9A9A9A"
    signal clicked()
    bug: panel.bug
    width: panel.bug.px(32); height: panel.bug.px(28)
    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
    size: 25
    color: idle
    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: button.clicked()
    }
  }

  readonly property Component previewPage: Preview { bug: panel.bug }
  readonly property Component recapPage: Recap { bug: panel.bug; onOpened: what => panel.open(what) }
  readonly property Component goalsPage: EventList {
    bug: panel.bug
    room: content.room
    onOpened: goal => panel.open({ goal })
  }
  readonly property Component shotsPage: ShotMap {
    bug: panel.bug
    room: content.room
    only: panel.period
    onPeriodPicked: period => panel.period = period
  }
  readonly property Component statsPage: Stats { bug: panel.bug }
  Component { id: goalCard; GoalCard { bug: panel.bug; goal: panel.opened.goal; room: content.room } }
  Component { id: clipPage; Clip { bug: panel.bug; video: panel.opened.video; room: content.room } }
}
