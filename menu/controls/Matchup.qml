import QtQuick
import qs.Commons as Commons
import "../../data/Game.js" as Game
import "../../lib"
import "../../scorebug"
import "../../scorebug/panel"

// A game as big as it is on TV. A click opens it.
Billboard {
  id: matchup

  required property var line            // see Schedule.line
  required property var strings
  required property var feed
  property real now: Date.now()         // for its clock
  signal picked()

  activeFocusOnTab: true
  Keys.onSpacePressed: picked()
  Keys.onReturnPressed: picked()

  bug: ScoreBug {
    still: true
    unit: matchup.width / 640
    strings: matchup.strings
    kitFor: matchup.feed.kit
    records: matchup.feed.records
    now: matchup.feed.now
    game: matchup.line
    clockSeconds: Game.secondsLeft(matchup.line, matchup.now)
  }
  Rectangle {
    anchors.fill: parent
    visible: matchup.activeFocus
    color: "transparent"
    border { width: 2; color: Commons.Color.accent }
  }
  ClickArea { onClicked: matchup.picked() }
}
