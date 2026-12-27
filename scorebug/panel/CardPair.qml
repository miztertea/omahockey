import QtQuick

// A player from each team, side by side: { photo, over, who, under }, or null.
Row {
  id: pair

  required property var bug
  property var away: null
  property var home: null

  width: parent.width
  spacing: bug.px(8)
  visible: !!away || !!home

  component Card: PlayerCard {
    property var player: null
    bug: pair.bug
    width: (pair.width - pair.spacing) / 2
    // Its place stays when only the other team has one.
    opacity: player ? 1 : 0
    photo: player?.photo ?? ""
    over: player?.over ?? ""
    who: player?.who ?? ""
    under: player?.under ?? ""
  }
  Card { player: pair.away; team: pair.bug.away.abbrev }
  Card { player: pair.home; team: pair.bug.home.abbrev; mirrored: true }
}
