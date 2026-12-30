import QtQuick
import "Clubs.js" as Clubs
import "Lineups.js" as Lineups
import "Meetings.js" as Meetings
import "Milestones.js" as Milestones
import "Players.js" as Players
import "Teams.js" as Teams

// Everything about players and teams that isn't about a game: who's close to a
// milestone, and what's looked up only while it's open.
Item {
  id: root

  // The tests point these elsewhere.
  property string api: "https://api-web.nhle.com/v1/"
  property string statsApi: "https://api.nhle.com/stats/rest/en/"
  property string recordsApi: "https://records.nhl.com/site/api/"
  property string storyApi: "https://forge-dapi.d3.nhle.com/v2/content/en-us/stories"
  property Traffic traffic: null
  property int minutes: 60              // a player or a team is good for
  required property string cacheDir

  property bool counting: false         // keep the milestones up to date
  property bool playing: false          // a followed game is on
  property var ahead: null              // the open game, if it's yet to start: { id, teams }, see Details.js
  property string person: ""            // the player that's open
  property string club: ""              // and the team
  property string hinted: ""            // a player who may be next, with the pointer on them
  property var teams: []                // whose pages to have before somebody opens them

  // As of before tonight's games, so nothing in them counts twice.
  readonly property var milestones: numbers.latest?.value ?? []
  readonly property real milestonesAt: numbers.latest?.at ?? 0
  readonly property var preview: matchup.value     // { lineups, meetings }
  readonly property var player: someone.value      // see Players.js
  readonly property var team: side.value           // see Clubs.js

  Lookup {
    id: numbers
    readonly property var latest: found.all ?? null
    topic: root.counting && (!root.playing || !latest) ? "all" : ""
    minutes: 180
    rank: Traffic.Quiet
    traffic: root.traffic
    pages: () => ["skaters", "goalies"].map(who => root.statsApi + "milestones/" + who)
    read: Milestones.parse
  }

  Lookup {
    id: matchup
    readonly property var teams: root.ahead?.teams ?? { away: {}, home: {} }
    topic: root.ahead?.id ?? ""
    minutes: 30
    traffic: root.traffic
    pages: topic => [
      root.storyApi + "/" + Lineups.storyFor(topic),
      root.api + "roster/" + teams.away.abbrev + "/current", root.api + "roster/" + teams.home.abbrev + "/current",
      root.recordsApi + "all-time-record-vs-franchise?cayenneExp=teamId=" + teams.home.id
        + "%20and%20opponentTeamId=" + teams.away.id
    ]
    // The lineups and the meetings are from different places: either will do.
    read: (story, away, home, record) => story || record
      ? { lineups: Lineups.parse(story, teams, { away, home }), meetings: Meetings.parse(record) } : null
  }

  // Their numbers change overnight.
  Lookup {
    id: someone
    topic: root.person
    early: root.hinted ? [root.hinted] : []
    earlyRank: Traffic.Open
    file: root.cacheDir + "/pages/player-"
    minutes: root.minutes
    traffic: root.traffic
    pages: topic => [
      root.api + "player/" + topic + "/landing",
      root.api + "edge/skater-detail/" + topic + "/now", root.api + "edge/goalie-detail/" + topic + "/now"
    ]
    read: Players.parse
  }

  Lookup {
    id: side
    topic: root.club
    early: root.teams
    file: root.cacheDir + "/pages/team-"
    minutes: root.minutes
    traffic: root.traffic
    pages: topic => {
      const number = Teams.find(topic)?.id ?? 0
      return [
        root.api + "roster/" + topic + "/current", root.api + "club-stats/" + topic + "/now",
        root.api + "edge/team-detail/" + number + "/now",
        root.storyApi + "?$limit=12&tags.slug=teamid-" + number,
        root.recordsApi + "franchise-detail?cayenneExp=mostRecentTeamId=" + number
      ]
    }
    read: Clubs.parse
  }
}
