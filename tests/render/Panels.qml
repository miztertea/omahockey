import QtQuick
import "../../lib/Demo.js" as Demo
import "../../scorebug"

// Every page of the panel under the scorebug, or the ones named.
Sheet {
  id: sheet

  name: "Panels"
  color: "#5A6B78"
  columns: 2; columnSpacing: 24; rowSpacing: 24

  Repeater {
    model: sheet.args.length ? sheet.args : ["goals", "goal", "shots", "stats", "recap", "preview"]
    delegate: Item {
      id: cell
      required property string modelData
      width: bug.implicitWidth; height: bug.implicitHeight

      ScoreBug {
        id: bug
        width: implicitWidth
        strings: sheet.strings
        kitFor: sheet.kitFor
        clickable: true
        mode: cell.modelData === "preview" ? "next" : "game"
        nextGame: ({ away: "TOR", home: "CAR", start: Date.parse("2026-12-26T19:00:00") })
        game: Demo.game(cell.modelData === "recap" ? "final" : "live")
        details: Demo.details()
        clockSeconds: game.seconds
        trayOpen: true
        Component.onCompleted: {
          if (cell.modelData === "goal") panel.open({ goal: game.events.find(e => e.who === "Svechnikov") })
          else panel.picked = cell.modelData
        }
      }
    }
  }
}
