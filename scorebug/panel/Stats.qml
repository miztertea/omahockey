import QtQuick
import "../../lib/Format.js" as Format

// The two teams' numbers: who's leading the way, the goalies, and everything
// else side by side.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  readonly property var stats: bug.details?.stats ?? []
  readonly property var best: bug.game?.best
  // The one in net now is the last.
  readonly property var goalies: bug.game?.goalies ?? { away: [], home: [] }

  function skater(player) {
    return player && {
      player: player.player, photo: player.photo, who: player.who,
      over: strings.t("recap.points").arg(player.goals).arg(player.assists),
      under: strings.tn("stats.shots", player.shots).arg(player.shots)
    }
  }
  function goalie(line) {
    return line && {
      player: line.player, photo: line.photo, who: line.who,
      over: strings.t("stats.saves").arg(line.saves).arg(line.shots),
      under: strings.t("recap.saved").arg(Format.saves(line.saves / line.shots))
    }
  }
  function starter(lines) { return lines.length > 1 ? `${lines[0].who}  ${lines[0].saves}/${lines[0].shots}` : "" }

  spacing: bug.px(8)

  Section {
    bug: page.bug
    visible: best.visible
    title: page.strings.t("team.leaders")
    CardPair { id: best; bug: page.bug; away: page.skater(page.best?.away); home: page.skater(page.best?.home) }
  }
  Section {
    bug: page.bug
    visible: goalies.visible
    title: page.strings.t("lineups.goalies")
    CardPair {
      id: goalies
      bug: page.bug
      away: page.goalie(page.goalies.away[page.goalies.away.length - 1])
      home: page.goalie(page.goalies.home[page.goalies.home.length - 1])
    }
    PlatePair {
      bug: page.bug
      width: parent.width
      label: page.strings.t("stats.starter")
      away: page.starter(page.goalies.away); home: page.starter(page.goalies.home)
    }
  }
  Section {
    bug: page.bug
    visible: page.stats.length > 0
    title: page.strings.t("preview.compare")
    Repeater {
      model: page.stats
      delegate: StatRow { required property var modelData; bug: page.bug; stat: modelData }
    }
  }
  Notice {
    bug: page.bug
    visible: !page.stats.length
    text: page.strings.t(page.bug.details ? "panel.noStats" : "panel.loading")
  }
}
