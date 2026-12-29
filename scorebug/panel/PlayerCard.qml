import QtQuick
import "../../lib"
import "../parts"

// A player: the picture at one end, a line in gold, the name, and a line of detail.
// Mirrored for the team on the right. A click opens the player's page.
Rectangle {
  id: card

  required property var bug
  // { player, team, photo, over, who, under }, with player the league's number
  // for them, if it's known.
  required property var line
  property string team: line?.team ?? ""
  property bool mirrored: false
  readonly property real pad: bug.px(8)

  height: bug.px(76)
  color: Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.16 : 0.06)

  ClickArea {
    id: mouse
    enabled: !!card.line?.player
    onContainsMouseChanged: if (card.line?.player) card.bug.playerHinted(card.line.player, containsMouse)
    onClicked: card.bug.playerAsked(card.line.player)
  }

  Photo {
    id: picture
    x: card.mirrored ? parent.width - width : 0
    width: Math.round(height * 1.08); height: parent.height
    bug: card.bug
    team: card.team; photo: card.line?.photo ?? ""
    mirrored: card.mirrored
  }
  Column {
    x: card.mirrored ? card.pad : picture.width + 1.25 * card.pad
    width: parent.width - picture.width - 2.25 * card.pad
    anchors.verticalCenter: parent.verticalCenter
    Line { text: card.line?.over ?? ""; size: 18; color: card.bug.gold }
    Line {
      text: card.line?.who ?? ""
      size: 21
      fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10
      color: "#FFFFFF"
    }
    Line { text: card.line?.under ?? ""; size: 18; bold: false; color: "#B0B0B0" }
  }
  component Line: BugText {
    bug: card.bug
    visible: text !== ""
    width: parent.width
    elide: Text.ElideRight
    horizontalAlignment: card.mirrored ? Text.AlignRight : Text.AlignLeft
  }
}
