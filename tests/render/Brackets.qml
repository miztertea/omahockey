import QtQuick
import Quickshell
import qs.Commons as Commons
import "../../data"
import "../../menu"
import "../spring.js" as Spring

// The playoffs projected, partly clinched and under way, or those of the years
// it's given, up to a certain game: "2006" or "2006:40".
Sheet {
  id: sheet

  function playoffsIn(stage) {
    const playoffs = Spring.playoffs()
    playoffs.year = 2027
    const underWay = stage === "running", { series } = playoffs
    for (const letter of Object.keys(series)) {
      // Two rounds are done, or none has begun.
      if (letter > "J" || (letter > "H" && !underWay)) delete series[letter]
      else if (!underWay) series[letter].forEach(team => { team.wins = 0 })
    }
    if (underWay) series.J.forEach(team => { team.wins = 2 })
    else playoffs.over = false
    if (stage === "projected") playoffs.clinched = []
    if (stage === "clinching") playoffs.clinched = ["CAR", "COL", "DAL", "MTL", "OTT"]
    return playoffs
  }
  readonly property var album: Album {
    cacheDir: Quickshell.env("HOME") + "/.cache/omarchy/miztertea.omahockey"; traffic: line
  }

  name: "Brackets"
  color: Commons.Color.popups.background
  columns: 2; columnSpacing: 50; rowSpacing: 50; margin: 30

  Traffic { id: line; protocols: sheet.protocols; beat: 10000 }
  Repeater {
    model: sheet.args.length ? sheet.args : ["projected", "clinching", "running", "1918", "1930", "1967", "1979",
      "2006", "2006:60", "2020"]
    delegate: PlayoffsTab {
      required property string modelData
      width: 1200; room: 680
      strings: sheet.strings
      feed: ({
        config: { teams: ["CAR", "BOS"] }, kit: sheet.kitFor, album: sheet.album, traffic: line,
        api: "", almanac: { recordsApi: "" },
        playoffs: sheet.playoffsIn(modelData),
        oldKit: ({ logo, primary, accent }) => ({
          primary, accent,
          logo: sheet.offline ? "" : "https://assets.nhle.com/logos/" + logo.replace("/", "/svg/") + "_dark.svg"
        })
      })
      Component.onCompleted: {
        const [year, count] = modelData.split(":").map(Number)
        if (year) goTo(year)
        if (count) stepTo(count)
      }
    }
  }
}
