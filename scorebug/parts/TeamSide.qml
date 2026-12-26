import QtQuick
import "../../data/Teams.js" as Teams

// One of the two teams on a ScoreBug, with all there is to draw about it.
QtObject {
  id: team

  required property var bug
  required property string side         // "away" or "home"

  readonly property bool isHome: side === "home"
  readonly property var reading: bug.game && !bug.nextMode ? bug.game[side] : null
  readonly property string abbrev: bug.nextMode ? bug.nextGame[side] : reading ? reading.abbrev : ""
  readonly property string record: bug.records[abbrev] || ""
  readonly property int score: reading ? reading.score : 0
  readonly property int shots: reading ? reading.shots : 0
  readonly property var attempts: bug.game && bug.game.shootout ? bug.game.shootout[side] : []

  readonly property color primary: Teams.colors(abbrev).primary
  readonly property color accent: Teams.colors(abbrev).accent
  readonly property color shade: Qt.darker(primary, 1.45)       // behind the logo
  readonly property color textColor: Teams.textOn(primary)

  // Its banners, if they're on.
  readonly property bool scoring: bug.goalBanner.running && bug.goalBanner.side === side
  readonly property bool winning: !scoring && bug.winBanner.running && bug.winBanner.side === side
}
