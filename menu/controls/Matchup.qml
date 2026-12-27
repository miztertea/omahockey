import QtQuick
import "../../data/Schedule.js" as Schedule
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

  bug: ScoreBug {
    still: true
    unit: matchup.width / 640
    strings: matchup.strings
    kitFor: matchup.feed.kit
    records: matchup.feed.records
    now: matchup.feed.now
    game: matchup.line
    clockSeconds: Schedule.secondsLeft(matchup.line, matchup.now)
  }
  ClickArea { onClicked: matchup.picked() }
}
