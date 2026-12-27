import QtQuick
import "../../data/Details.js" as Details
import "../../lib/Format.js" as Format
import "../parts"

// Before the game: the matchup, the goalies, who's hot, how both teams have
// been going, and where to watch.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  readonly property var details: bug.details
  readonly property var goalies: details?.goalies ?? { away: [], home: [] }

  spacing: bug.px(8)

  // The channels where you are, or all of them.
  readonly property string channels: {
    const country = bug.locale.split(/[_-]/)[1] ?? "", all = details?.tv ?? []
    const local = all.filter(tv => tv.country === country)
    return [...new Set((local.length ? local : all).map(tv => tv.network))].join(", ")
  }
  readonly property string series: {
    if (!details) return ""
    const games = details.series, away = bug.away.abbrev, home = bug.home.abbrev
    if (!games.length) return strings.t("series.first")
    const wins = [Details.won(games, away), Details.won(games, home)]
    if (wins[0] === wins[1]) return strings.t("series.tied").arg(wins[0]).arg(wins[1])
    const leader = wins[0] > wins[1] ? away : home
    return strings.t("series.leads").arg(leader).arg(Math.max(...wins)).arg(Math.min(...wins))
  }

  Billboard { bug: page.bug }

  // The team's one of a pair of cards.
  component Card: PlayerCard {
    bug: page.bug
    width: (page.width - page.spacing) / 2
    team: mirrored ? page.bug.home.abbrev : page.bug.away.abbrev
  }
  component GoalieCard: Card {
    property var goalie: null
    visible: !!goalie
    photo: goalie?.photo ?? ""
    over: goalie?.record ?? ""
    who: goalie?.who ?? ""
    under: goalie ? page.strings.t("preview.goalie").arg(Format.saves(goalie.saved)).arg(goalie.average.toFixed(2)) : ""
  }
  component HotCard: Card {
    property string key: ""
    property var player: null
    photo: player?.photo ?? ""
    over: player ? page.strings.t("preview." + key).arg(player.value) : ""
    who: player?.who ?? ""
    under: page.strings.t("preview.lastFive")
  }

  component Pair: PlatePair { bug: page.bug; width: page.width }

  Row {
    spacing: page.spacing
    visible: page.goalies.away.length > 0 && page.goalies.home.length > 0
    GoalieCard { goalie: page.goalies.away[0] }
    GoalieCard { goalie: page.goalies.home[0]; mirrored: true }
  }
  Pair {
    readonly property var backups: [page.goalies.away[1], page.goalies.home[1]]
      .map(goalie => goalie ? [goalie.who, goalie.record].join("  ") : "")
    label: page.strings.t("preview.backups")
    away: backups[0]; home: backups[1]
  }
  Repeater {
    model: page.details?.hot ?? []
    delegate: Row {
      id: pair
      required property var modelData
      spacing: page.spacing
      HotCard { key: pair.modelData.key; player: pair.modelData.away }
      HotCard { key: pair.modelData.key; player: pair.modelData.home; mirrored: true }
    }
  }

  Item {
    width: parent.width; height: page.bug.px(26)
    visible: (page.details?.form.away.length ?? 0) > 0
    FormStrip { bug: page.bug; results: page.details?.form.away ?? [] }
    BugText {
      bug: page.bug
      anchors.centerIn: parent
      text: page.strings.t("preview.lastTen")
      size: 18
      bold: false
      maxWidth: page.bug.px(110)
      color: "#9A9A9A"
    }
    FormStrip { bug: page.bug; anchors.right: parent.right; results: page.details?.form.home ?? []; mirrored: true }
  }

  Pair {
    label: page.strings.t("preview.out")
    away: page.details?.out.away.join(", ") ?? ""; home: page.details?.out.home.join(", ") ?? ""
  }
  Column {
    width: parent.width
    Repeater {
      model: page.details?.season ?? []
      delegate: StatRow { required property var modelData; bug: page.bug; stat: modelData }
    }
  }
  Pair {
    away: page.series
    home: page.channels ? page.strings.t("preview.tv").arg(page.channels) : ""
  }
  BugText {
    bug: page.bug
    visible: !page.details
    text: page.strings.t("panel.loading")
    size: 20
    bold: false
    color: "#9A9A9A"
  }
}
