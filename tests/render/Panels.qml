import QtQuick
import "../../lib/Demo.js" as Demo
import "../../scorebug"
import "../../scorebug/panel"

// Every page of the panel under the scorebug, or the ones named. period2 is the
// shot map for that one, with the ends turned.
Sheet {
  id: sheet

  name: "Panels"
  color: "#5A6B78"
  columns: 2; columnSpacing: 24; rowSpacing: 24

  Repeater {
    model: sheet.args.length ? sheet.args : ["goals", "goal", "shots", "period2", "stats", "recap", "preview", "videos"]
    delegate: Item {
      id: cell
      required property string modelData
      width: panel.width; height: panel.y + panel.height

      ScoreBug {
        id: bug
        width: parent.width
        strings: sheet.strings
        kitFor: sheet.kitFor
        records: ({ TOR: "15-15-5", CAR: "27-6-3" })
        now: Date.parse("2026-12-26T16:46:00")
        clickable: true
        mode: cell.modelData === "preview" ? "next" : "game"
        nextGame: ({ away: "TOR", home: "CAR", start: Date.parse("2026-12-26T19:00:00") })
        game: Object.assign(Demo.game(cell.modelData === "recap" ? "final" : "live"),
          { radio: { away: "-", home: "-" } })
        details: Demo.details()
        videos: Demo.videos()
        clockSeconds: game.seconds

        GamePanel {
          id: panel
          bug: bug
          shown: true
          pinned: cell.modelData === "stats"
          radio: cell.modelData === "stats" ? "home" : ""
          Component.onCompleted: {
            if (cell.modelData === "period2") period = 2
            if (cell.modelData === "goal") open({ goal: bug.game.events.find(e => e.who === "Svechnikov") })
            else picked = cell.modelData === "period2" ? "shots" : cell.modelData
          }
        }
      }
    }
  }
}
