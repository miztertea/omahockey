import QtQuick
import QtQuick.Controls
import "../../data/Teams.js" as Teams
import "../../lib"
import "../parts"

// Everything the league has put up from this game, or before it, from either
// team's last ones.
Column {
  id: page

  required property var bug
  required property string side
  property real room: Infinity
  signal opened(var what)
  signal picked(string side)

  readonly property var strings: bug.strings
  readonly property bool older: !!bug.videos && !bug.videos.game
  readonly property var list: bug.videos?.[older ? side : "game"] ?? []

  spacing: bug.px(8)

  TeamPick {
    id: pick
    visible: page.older
    bug: page.bug; side: page.side
    onPicked: side => page.picked(side)
  }
  BugText {
    id: heading
    visible: page.older
    bug: page.bug
    text: page.strings.t("videos.latest").arg(Teams.nickname(page.bug[page.side].abbrev))
    size: 19
    color: page.bug.gold
  }
  GridView {
    id: grid
    readonly property real most: page.room - (page.older ? pick.height + heading.height + 2 * page.spacing : 0)

    visible: count > 0
    width: page.width
    // Half a row more than fits says there are others.
    height: Math.min(Math.ceil(count / 3), 2.5, Math.max(1, most / cellHeight)) * cellHeight
    // The last column stays clear of the scroll mark.
    cellWidth: Math.floor((width - page.bug.px(4)) / 3); cellHeight: page.bug.px(170)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: page.list
    ScrollBar.vertical: ScrollMark { thickness: page.bug.px(4); color: "#6A6A6A" }

    delegate: Tile {
      required property var modelData
      bug: page.bug
      width: grid.cellWidth - page.bug.px(8)
      picture: modelData.picture; title: modelData.title; seconds: modelData.seconds
      onClicked: page.opened({ video: modelData.id, title: modelData.title })
    }
  }
  Notice {
    bug: page.bug
    visible: page.list.length === 0
    text: page.bug.videos ? page.strings.t("videos.none") : page.bug.waiting
  }
}
