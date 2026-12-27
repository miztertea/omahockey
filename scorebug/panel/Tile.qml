import QtQuick
import "../../lib/Format.js" as Format
import "../parts"

// A picture with a title under it: a video, or a story without a length.
Item {
  id: tile

  required property var bug
  property string picture: ""
  property string title: ""
  property int seconds: -1
  readonly property bool isVideo: seconds >= 0
  signal clicked()

  height: frame.height + bug.px(50)

  Rectangle {
    id: frame
    width: parent.width; height: Math.round(width * 9 / 16)
    radius: tile.bug.px(4)
    color: "#000000"
    clip: true
    Picture {
      bug: tile.bug
      anchors.fill: parent
      address: tile.picture
      fillMode: Image.PreserveAspectCrop
      opacity: mouse.containsMouse ? 1 : 0.82
    }
    Rectangle {
      visible: tile.isVideo
      anchors.centerIn: parent
      width: tile.bug.px(38); height: width; radius: width / 2
      color: mouse.containsMouse ? tile.bug.gold : Qt.rgba(0, 0, 0, 0.6)
      BugText {
        bug: tile.bug
        anchors.centerIn: parent
        text: "\u{F040A}"
        size: 30
        color: mouse.containsMouse ? tile.bug.ink : "#FFFFFF"
      }
    }
    Rectangle {
      visible: tile.isVideo
      anchors { right: parent.right; bottom: parent.bottom; margins: tile.bug.px(5) }
      width: length.implicitWidth + tile.bug.px(10); height: tile.bug.px(20)
      radius: tile.bug.px(3)
      color: Qt.rgba(0, 0, 0, 0.75)
      BugText {
        id: length
        bug: tile.bug
        anchors.centerIn: parent
        text: Format.clock(tile.seconds)
        size: 16
        color: "#FFFFFF"
      }
    }
    Rectangle {
      anchors.fill: parent
      radius: parent.radius
      color: "transparent"
      border.color: tile.bug.gold
      border.width: mouse.containsMouse ? Math.max(1, tile.bug.px(2)) : 0
    }
  }
  BugText {
    bug: tile.bug
    anchors { top: frame.bottom; topMargin: tile.bug.px(5) }
    width: frame.width
    text: tile.title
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
    onClicked: tile.clicked()
  }
}
