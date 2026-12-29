import QtQuick
import Quickshell
import "../../data"
import "../../data/Linescore.js" as Linescore
import "../../lib/Demo.js" as Demo
import "../../scorebug"
import "../../scorebug/panel"

// Every page of the panel under the scorebug, or the ones named. period2 is the
// shot map for that one, with the ends turned. player, goalie and teams are the
// league's own, as of now.
Sheet {
  id: sheet

  name: "Panels"
  wallpaper: true
  Traffic { id: line; protocols: sheet.protocols; beat: 10000 }
  readonly property var album: Album {
    cacheDir: Quickshell.env("HOME") + "/.cache/omarchy/miztertea.omahockey"; traffic: line
  }
  columns: 2; columnSpacing: 24; rowSpacing: 24

  Repeater {
    model: sheet.args.length ? sheet.args : ["game", "recap", "shootout", "shots", "period2", "stats",
      "goal", "preview", "lineup", "videos", "player", "goalie", "teams"]
    delegate: Item {
      id: cell
      required property string modelData
      width: panel.width; height: panel.y + panel.height

      Almanac {
        id: books
        cacheDir: sheet.album.cacheDir; traffic: line
        person: panel.person; club: panel.club
      }
      ScoreBug {
        id: bug
        width: parent.width
        strings: sheet.strings
        album: sheet.album
        kitFor: sheet.kitFor
        records: ({ TOR: "15-15-5", CAR: "27-6-3" })
        now: Date.parse("2026-12-26T16:46:00")
        clickable: true
        mode: ["preview", "lineup"].includes(cell.modelData) ? "next" : "game"
        nextGame: ({ away: "TOR", home: "CAR", start: Date.parse("2026-12-26T19:00:00") })
        game: Object.assign(Demo.game({ recap: "final", shootout: "so" }[cell.modelData] ?? "live"),
          { radio: { away: "-", home: "-" } })
        details: Demo.details()
        videos: Demo.videos()
        almanac: Object.assign(Demo.almanac(), { player: books.player, team: books.team })
        clockSeconds: game.seconds

        GamePanel {
          id: panel
          bug: bug
          shown: true
          pinned: cell.modelData === "stats"
          radio: cell.modelData === "stats" ? "home" : ""
          Component.onCompleted: {
            if (cell.modelData === "period2") period = 2
            if (cell.modelData === "goal")
              open({ goal: Linescore.goals(bug.game).find(({ who }) => who === "Svechnikov") })
            else if (cell.modelData === "player") open({ player: "8478427" })
            else if (cell.modelData === "goalie") open({ player: "8481611" })
            else picked = ({ period2: "shots", lineup: "teams" })[cell.modelData] ?? cell.modelData
          }
        }
      }
    }
  }
}
