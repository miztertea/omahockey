import QtQuick

// A player from the chest up, with a light behind the head. The league frames all
// of its pictures alike: the head is in the middle, from 22% to 63% of the way down.
Item {
  id: headshot

  required property var bug
  required property string photo
  property real zoom: 1.7               // the whole picture's height, to this one's
  property real headroom: 0.1          // over the head
  readonly property bool ready: picture.status === Image.Ready

  Image {
    visible: headshot.ready
    anchors.horizontalCenter: parent.horizontalCenter
    y: headshot.height * (headshot.headroom + 0.2 * headshot.zoom) - height / 2
    width: height; height: headshot.height * 0.78 * headshot.zoom
    source: "glow.svg"
    sourceSize: Qt.size(128, 128)
    opacity: 0.45
  }
  Picture {
    id: picture
    bug: headshot.bug
    anchors.horizontalCenter: parent.horizontalCenter
    y: headshot.height * (headshot.headroom - 0.22 * headshot.zoom)
    width: height; height: headshot.height * headshot.zoom
    address: headshot.photo
    fillMode: Image.PreserveAspectFit
  }
}
