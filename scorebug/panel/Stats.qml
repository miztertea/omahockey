import QtQuick
import qs.Commons as Commons
import "../../data/Details.js" as Details
import "../parts"

// The two teams' numbers, side by side.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  // The saves come with the game itself, and go under the shots.
  readonly property var stats: {
    const [shots, ...others] = bug.details?.stats ?? [], saves = bug.game?.saves
    return shots ? [shots, ...(saves ? [Details.successes("saves", saves.away, saves.home)] : []), ...others] : []
  }

  function words({ key }, value) {
    return key === "faceoffWinningPctg" ? strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(value * 100)))
      : String(value)
  }

  Matchup { bug: page.bug }
  Repeater {
    model: page.stats
    delegate: Versus {
      required property var modelData
      bug: page.bug
      label: page.strings.t("stat." + modelData.key)
      away: page.words(modelData, modelData.away); home: page.words(modelData, modelData.home)
      compared: true; part: modelData.part
    }
  }
  BugText {
    bug: page.bug
    visible: !page.stats.length
    text: page.strings.t(page.bug.details ? "panel.noStats" : "panel.loading")
    size: 20
    bold: false
    color: "#9A9A9A"
  }
}
