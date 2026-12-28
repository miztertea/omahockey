import qs.Commons as Commons
import "../../data/Standings.js" as Standings
import "../../data/Teams.js" as Teams
import "../../lib/Settings.js" as Settings
import "../../menu"

// The league table, made up.
Sheet {
  id: sheet

  readonly property var feed: ({
    config: Settings.read({ teams: ["CAR", "BOS"] }), kit: kitFor, whyEmpty: (isKnown, none) => none,
    standings: Standings.cleanTable(Teams.TEAMS.map(({ abbrev }, i) => {
      const rank = i % 8 + 1, wins = 30 - 2 * rank, losses = 4 + 2 * rank
      return {
        abbrev, rank, wins, losses, overtime: 3, played: 37, points: 2 * wins + 3, goals: 45 - 10 * rank,
        lastTen: `${10 - rank}-${rank - 1}-1`, streak: rank < 5 ? "W" + rank : "OT1", clinched: rank < 2
      }
    }))
  })

  name: "Standings"
  color: Commons.Color.popups.background

  StandingsTab { grow: Number(sheet.args[0] ?? 1); width: 1050 * grow; strings: sheet.strings; feed: sheet.feed }
}
