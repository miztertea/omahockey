import QtQuick
import "../../lib/Demo.js" as Demo
import "../../lib/Settings.js" as Settings
import "../../scorebug"

// Every design in every situation. --low has them as they are along the bottom
// of the screen, and --columns=2 fewer to a row.
Sheet {
  id: sheet

  readonly property bool low: args.includes("--low")
  readonly property string columnsArg: args.find(arg => arg.startsWith("--columns=")) || "--columns=6"
  readonly property var picked: args.filter(arg => !arg.startsWith("--"))
  readonly property var situations: picked.length ? picked
    : ["live", "pp", "en", "int", "so", "ot", "final", "next", "pregame", "list", "tray", "goal", "win"]
  readonly property real evening: Date.parse("2026-12-26T19:00:00")

  function gameIn(situation) {
    if (situation === "win") return Demo.game("won")
    if (!["tray", "next", "pregame", "goal"].includes(situation)) return Demo.game(situation)
    const game = Demo.game("live")
    if (situation === "pregame") {
      game.state = "PRE"
      game.start = evening
      game.home.score = game.away.score = 0
    }
    return game
  }

  name: "Designs"
  color: "#5A6B78"
  columns: Number(columnsArg.split("=")[1]); columnSpacing: 24; rowSpacing: 18

  Repeater {
    model: sheet.situations
    delegate: Repeater {
      id: line
      required property string modelData
      model: Object.keys(Settings.DESIGNS)
      delegate: Item {
        id: cell
        required property string modelData
        readonly property string situation: line.modelData
        readonly property bool open: situation === "list" || situation === "tray"
        width: open ? bug.implicitWidth : bug.stripItem.width; height: bug.implicitHeight + 4

        ScoreBug {
          id: bug
          x: (parent.width - width) / 2; y: low ? parent.height - stripH : 0
          design: cell.modelData
          low: sheet.low
          clickable: true
          strings: sheet.strings
          logoFor: sheet.logoFor
          records: ({ TOR: "12-21-6", CAR: "27-6-3" })
          winText: "CANES WIN"
          mode: cell.situation === "next" ? "next" : "game"
          nextGame: ({ away: "TOR", home: "CAR", start: sheet.evening })
          game: sheet.gameIn(cell.situation)
          clockSeconds: game.seconds
          penaltySeconds: game.situation ? game.situation.seconds : -1
          board: cell.situation === "live" ? [] : Demo.board(game, Date.now())
          listOpen: cell.situation === "list"
          trayOpen: cell.situation === "tray"
        }
        Connections {
          target: sheet
          function onReady() {
            if (cell.situation === "goal") bug.celebrateGoal("home", true, false)
            if (cell.situation === "win") bug.celebrateWin("home")
          }
        }
      }
    }
  }
}
