import QtQuick
import "../parts"

// A player: the picture, a line in gold, the name, and a line of detail.
// Mirrored for the team on the right. A click opens the player's page.
Rectangle {
  id: card

  required property var bug
  property string player: ""            // the league's number for them, if it's known
  property string team: ""
  property string photo: ""
  property string over: ""
  property string who: ""
  property string under: ""
  property bool mirrored: false
  readonly property real pad: bug.px(8)

  height: bug.px(76)
  radius: bug.px(6)
  color: Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.16 : 0.06)

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: card.player !== ""
    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: card.bug.playerAsked(card.player)
  }

  Photo {
    id: picture
    x: card.mirrored ? parent.width - width - card.pad : card.pad
    anchors.verticalCenter: parent.verticalCenter
    width: height; height: parent.height - 2 * card.pad
    bug: card.bug
    team: card.team; photo: card.photo
  }
  Column {
    x: card.mirrored ? card.pad : picture.width + 2 * card.pad
    width: parent.width - picture.width - 3 * card.pad
    anchors.verticalCenter: parent.verticalCenter
    Line { text: card.over; size: 18; color: card.bug.gold }
    Line { text: card.who; size: 21; color: "#FFFFFF" }
    Line { text: card.under; size: 18; bold: false; color: "#9A9A9A" }
  }
  component Line: BugText {
    bug: card.bug
    visible: text !== ""
    width: parent.width
    elide: Text.ElideRight
    horizontalAlignment: card.mirrored ? Text.AlignRight : Text.AlignLeft
  }
}
