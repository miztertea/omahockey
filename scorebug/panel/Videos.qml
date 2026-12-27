import QtQuick
import QtQuick.Controls
import "../../lib"
import "../../lib/Format.js" as Format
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

  width: parent?.width ?? 0
  // Half a row more than fits says there are others.
  height: count ? Math.min(rows, 2.5, Math.max(1, room / cellHeight)) * cellHeight : bug.px(30)
  cellWidth: Math.floor(width / 3); cellHeight: bug.px(170)
  clip: true
  boundsBehavior: Flickable.StopAtBounds
  model: bug.videos ?? []
  ScrollBar.vertical: ScrollMark { width: Math.max(2, page.bug.px(4)); color: "#6A6A6A" }

  delegate: Item {
    id: tile
    required property var modelData
    width: page.cellWidth; height: page.cellHeight

    Rectangle {
      id: frame
      width: parent.width - page.bug.px(8); height: Math.round(width * 9 / 16)
      radius: page.bug.px(4)
      color: "#000000"
      clip: true
      Image {
        anchors.fill: parent
        source: tile.modelData.picture
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        opacity: mouse.containsMouse ? 1 : 0.82
      }
      Rectangle {
        anchors.centerIn: parent
        width: page.bug.px(38); height: width; radius: width / 2
        color: mouse.containsMouse ? page.bug.gold : Qt.rgba(0, 0, 0, 0.6)
        BugText {
          bug: page.bug
          anchors.centerIn: parent
          text: "\u{F040A}"
          size: 30
          color: mouse.containsMouse ? page.bug.ink : "#FFFFFF"
        }
      }
      Rectangle {
        anchors { right: parent.right; bottom: parent.bottom; margins: page.bug.px(5) }
        width: length.implicitWidth + page.bug.px(10); height: page.bug.px(20)
        radius: page.bug.px(3)
        color: Qt.rgba(0, 0, 0, 0.75)
        BugText {
          id: length
          bug: page.bug
          anchors.centerIn: parent
          text: Format.clock(tile.modelData.seconds)
          size: 16
          color: "#FFFFFF"
        }
      }
      Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.color: page.bug.gold
        border.width: mouse.containsMouse ? Math.max(1, page.bug.px(2)) : 0
      }
    }
    BugText {
      bug: page.bug
      anchors { top: frame.bottom; topMargin: page.bug.px(5) }
      width: frame.width
      text: tile.modelData.title
      size: 18
      bold: false
      wrapMode: Text.WordWrap
      maximumLineCount: 2
      elide: Text.ElideRight
      color: "#FFFFFF"
    }
    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: page.opened({ video: tile.modelData.id, title: tile.modelData.title })
    }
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
