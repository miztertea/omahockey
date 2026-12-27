import QtQuick
import "../../lib"
import "../parts"

// All about the game on the strip: what to expect before it, the goals, shots
// and numbers during it, and the stars and highlights after.
DropPanel {
  id: panel

  readonly property var details: bug.details
  readonly property var pages: bug.nextMode || bug.pregame ? ["preview"]
    : (bug.ended ? ["recap"] : []).concat(["goals", "shots", "stats"])
  property string picked: ""
  readonly property string page: pages.includes(picked) ? picked : pages[0]
  // Over the pages: { goal } or { video, title }.
  property var opened: null
  function open(what) { opened = what }

  onVisibleChanged: if (!visible) { opened = null; picked = "" }
  // It was about another game.
  readonly property string gameId: bug.nextMode ? "" : bug.shownId
  onGameIdChanged: opened = null

  // Slides out from the strip.
  property real back: shown ? 0 : 1
  Behavior on back { EaseOut {} }
  transform: Translate { y: (panel.bug.low ? 1 : -1) * panel.back * panel.pad }

  width: Math.max(bug.stripItem.width, bug.px(bug.widest))
  bodyH: body.height

  Column {
    id: body
    x: panel.bug.px(12); y: panel.pad
    width: panel.width - 2 * x
    spacing: panel.bug.px(8)

    Tabs {
      id: tabs
      visible: !panel.opened && panel.pages.length > 1
      bug: panel.bug
      names: panel.pages
      value: panel.page
      onPicked: name => panel.picked = name
    }
    Pill {
      id: backButton
      visible: panel.opened !== null
      bug: panel.bug
      text: "‹  " + (panel.opened?.title ?? panel.bug.strings.t("panel.goals"))
      onClicked: panel.opened = null
    }
    Loader {
      id: content
      readonly property real above: Math.max(tabs.visible ? tabs.height : 0, backButton.visible ? backButton.height : 0)
      // Nothing to keep up to date while it's closed.
      active: panel.visible
      width: parent.width
      sourceComponent: !panel.opened ? panel[panel.page + "Page"] : panel.opened.goal ? goalCard : clipPage
      property real room: panel.room - (above > 0 ? above + body.spacing : 0)
    }
  }

  readonly property Component previewPage: Preview { bug: panel.bug }
  readonly property Component recapPage: Recap { bug: panel.bug; onOpened: what => panel.open(what) }
  readonly property Component goalsPage: EventList {
    bug: panel.bug
    room: content.room
    onOpened: goal => panel.open({ goal })
  }
  readonly property Component shotsPage: Rink { bug: panel.bug; room: content.room }
  readonly property Component statsPage: Stats { bug: panel.bug }
  Component { id: goalCard; GoalCard { bug: panel.bug; goal: panel.opened.goal; room: content.room } }
  Component { id: clipPage; Clip { bug: panel.bug; video: panel.opened.video; room: content.room } }
}
