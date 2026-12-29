import QtQuick
import "../../lib/Format.js" as Format
import "../parts"

// A shot: whose, what kind and what came of it, from how far, and when. A click
// on a goal opens it, and on any other the player's page.
EventRow {
  id: row

  required property var shot            // see Shots.js
  required property var goal            // that it was, see Linescore.goals, or null
  required property bool hasClip
  required property string distance
  signal opened()

  team: bug[shot.side].abbrev; event: shot
  what: Format.shot(shot, goal, bug.strings); whatColor: goal ? "#FFFFFF" : "#B0B0B0"
  color: goal ? Qt.alpha(bug.gold, pointedAt ? 0.34 : 0.17) : Qt.rgba(1, 1, 1, pointedAt ? 0.18 : 0.05)
  clickable: goal !== null || shot.player !== ""
  onPointedAtChanged: bug.playerHinted(pointedAt && !goal ? shot.player : "")
  onClicked: goal ? opened() : bug.playerAsked(shot.player)
  BugText { bug: row.bug; text: row.hasClip ? "▶" : ""; color: bug.gold; size: 19 }
  BugText {
    bug: row.bug
    width: bug.px(70)
    horizontalAlignment: Text.AlignRight
    text: row.distance
    color: "#FFFFFF"
    size: 19
  }
}
