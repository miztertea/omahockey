import QtQuick
import "../../lib/Format.js" as Format
import "../parts"

// A penalty: whose, what for, how long and when. A click opens the player's page.
EventRow {
  id: row

  required property var penalty         // see Events.js

  width: parent.width
  team: penalty.team
  event: penalty.who ? penalty : { who: bug.strings.t("bench") }
  what: penalty.what; when: Format.goalTime(penalty, bug.strings)
  clickable: penalty.player !== ""
  onPointedAtChanged: bug.playerHinted(pointedAt ? penalty.player : "")
  onClicked: bug.playerAsked(penalty.player)
  BugText {
    bug: row.bug
    text: bug.strings.t(row.penalty.major ? "major" : "minor").arg(row.penalty.mins)
    color: bug.amber
    size: 19
  }
}
