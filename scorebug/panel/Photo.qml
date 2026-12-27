import QtQuick
import "../../lib"

// A player on the team's color, or its logo without a picture.
Rectangle {
  id: frame

  required property var bug
  required property string team
  required property string photo

  radius: bug.px(6)
  color: bug.kitFor(team).primary
  Logo {
    anchors.centerIn: parent
    visible: picture.status !== Image.Ready
    width: parent.width * 0.8; height: width
    source: frame.bug.kitFor(frame.team).logo
  }
  Picture {
    id: picture
    bug: frame.bug
    anchors.fill: parent
    address: frame.photo
    fillMode: Image.PreserveAspectFit
  }
}
