import QtQuick
import QtQuick.Controls
import "../../data/Teams.js" as Teams
import "../../lib"
import "../parts"

// Everything the league has put up from this game, or before it, from the
// team's last ones.
GridView {
  id: page

  required property var bug
  property real room: Infinity
  signal opened(var what)

  readonly property var strings: bug.strings
  readonly property int rows: Math.ceil(count / 3)
  readonly property bool older: bug.nextMode || bug.pregame

  width: parent?.width ?? 0
  // Half a row more than fits says there are others.
  height: (headerItem?.height ?? 0)
    + (count ? Math.min(rows, 2.5, Math.max(1, (room - bug.px(32)) / cellHeight)) * cellHeight : bug.px(30))
  cellWidth: Math.floor(width / 3); cellHeight: bug.px(170)
  clip: true
  boundsBehavior: Flickable.StopAtBounds
  model: bug.videos ?? []
  ScrollBar.vertical: ScrollMark { width: Math.max(2, page.bug.px(4)); color: "#6A6A6A" }

  header: Item {
    width: page.width; height: page.older && page.count ? page.bug.px(32) : 0
    visible: height > 0
    Heading {
      bug: page.bug
      text: page.strings.t("videos.latest").arg(Teams.nickname(page.bug[page.bug.ourSide].abbrev))
    }
  }

  delegate: Tile {
    required property var modelData
    bug: page.bug
    width: page.cellWidth - page.bug.px(8)
    picture: modelData.picture; title: modelData.title; seconds: modelData.seconds
    onClicked: page.opened({ video: modelData.id, title: modelData.title })
  }

  BugText {
    bug: page.bug
    visible: page.count === 0
    text: page.strings.t(page.bug.videos ? "videos.none" : "panel.loading")
    size: 20
    bold: false
    color: "#9A9A9A"
  }
}
