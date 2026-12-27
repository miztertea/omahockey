import QtQuick

// A player from each team, side by side: { player, photo, over, who, under }, or null.
Row {
  id: pair

  required property var bug
  property var away: null
  property var home: null

  width: parent.width
  spacing: bug.px(8)
  visible: !!away || !!home

  component Card: PlayerCard {
    property var line: null
    bug: pair.bug
    width: (pair.width - pair.spacing) / 2
    // Its place stays when only the other team has one.
    opacity: line ? 1 : 0
    player: line?.player ?? ""
    photo: line?.photo ?? ""
    over: line?.over ?? ""
    who: line?.who ?? ""
    under: line?.under ?? ""
  }
  Card { line: pair.away; team: pair.bug.away.abbrev }
  Card { line: pair.home; team: pair.bug.home.abbrev; mirrored: true }
}
