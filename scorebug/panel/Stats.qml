import QtQuick
import qs.Commons as Commons
import "../parts"

// The two teams' numbers, side by side.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  readonly property var stats: bug.details?.stats ?? []

  function words({ key }, value) {
    return key === "faceoffWinningPctg" ? strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(value * 100)))
      : String(value)
  }
  function goalie(line) {
    return line ? strings.t("panel.saves").arg(line.who).arg(line.saves).arg(line.shots) : ""
  }

  Matchup { bug: page.bug }
  Repeater {
    model: page.stats
    delegate: Versus {
      required property var modelData
      bug: page.bug
      label: page.strings.t("stat." + modelData.key)
      away: page.words(modelData, modelData.away); home: page.words(modelData, modelData.home)
      part: modelData.part
    }
  }
  Repeater {
    readonly property var goalies: page.bug.game?.goalies ?? { away: [], home: [] }
    model: Math.max(goalies.away.length, goalies.home.length)
    delegate: Versus {
      required property int index
      readonly property var lines: page.bug.game?.goalies
      bug: page.bug
      label: index === 0 ? page.strings.t("stat.saves") : ""
      away: page.goalie(lines?.away[index]); home: page.goalie(lines?.home[index])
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
