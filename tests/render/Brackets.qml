import QtQuick
import qs.Commons as Commons
import "../../lib/Demo.js" as Demo
import "../../menu"

// The playoffs projected, partly clinched, under way and won.
Sheet {
  id: sheet

  function playoffsIn(stage) {
    const playoffs = Demo.playoffs()
    if (stage === "won") return playoffs
    playoffs.year = 2027
    const underWay = stage === "under way", { series } = playoffs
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

  name: "Brackets"
  color: Commons.Color.popups.background
  columns: 2; columnSpacing: 50; rowSpacing: 50; margin: 30

  Repeater {
    model: ["projected", "clinching", "under way", "won"]
    delegate: PlayoffsTab {
      required property string modelData
      width: 1000
      strings: sheet.strings
      feed: ({ config: { teams: ["CAR", "BOS"] }, logo: sheet.logoFor })
      playoffs: sheet.playoffsIn(modelData)
    }
  }
}
