import QtQuick

// A player, on the team's color.
Rectangle {
  id: frame

  required property var bug
  required property string team
  required property string photo

  radius: bug.px(6)
  color: bug.kitFor(team).primary
  Image {
    anchors.fill: parent
    source: frame.photo
    sourceSize: Qt.size(frame.width * 2, frame.height * 2)
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    mipmap: true
  }
}
