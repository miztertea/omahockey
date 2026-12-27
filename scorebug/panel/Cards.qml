import QtQuick

// Players side by side, as many to a row as asked for:
// [{ player, team, photo, over, who, under }].
Grid {
  id: cards

  required property var bug
  required property var players
  property bool small: false            // for pages with a lot of them

  width: parent?.width ?? 0
  columns: 3
  spacing: bug.px(8)
  Repeater {
    model: cards.players
    delegate: PlayerCard {
      required property var modelData
      bug: cards.bug
      width: Math.floor((cards.width - (cards.columns - 1) * cards.spacing) / cards.columns)
      height: cards.bug.px(cards.small ? 66 : 76)
      player: modelData.player; team: modelData.team; photo: modelData.photo
      over: modelData.over; who: modelData.who; under: modelData.under ?? ""
    }
  }
}
