import QtQuick
import qs.Commons

// The league's logos are 960x640 with the mark padded in the middle: this draws
// the whole 3:2 canvas as tall as the box, so the mark itself fills it, from
// twice the size to keep the edges crisp.
Image {
  required property var bug
  required property var team
  required property real boxHeight

  height: boxHeight * 0.98
  width: Math.round(height * 1.5)
  sourceSize: Qt.size(Math.round(width * 2), Math.round(height * 2))
  fillMode: Image.PreserveAspectFit
  mipmap: true
  asynchronous: true
  source: team.abbrev ? bug.logoFor(team.abbrev) : ""
  opacity: status === Image.Ready ? 1 : 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(180) } }
}
