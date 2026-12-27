import QtQuick
import "../../data/Details.js" as Details
import "../../data/Milestones.js" as Milestones
import "../../lib/Format.js" as Format
import "../parts"

// Before the game: the matchup, the goalies, who's hot or close to a milestone,
// how both teams have been going, and where to watch.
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

  function goalie(line) {
    return line && {
      player: line.player, photo: line.photo, over: line.record, who: line.who,
      under: strings.t("preview.goalie").arg(Format.saves(line.saved)).arg(line.average.toFixed(2))
    }
  }
  function hot(key, { player, photo, who, value }) {
    return { player, photo, who, over: strings.t("preview." + key).arg(value), under: strings.t("preview.lastFive") }
  }

  function nearing(side) {
    return Milestones.near(bug.almanac?.milestones ?? [], details?.id ?? "", bug[side].abbrev).map(m => ({
      player: m.player, photo: m.photo, who: m.who,
      over: strings.t("preview.milestone"), under: Format.milestone(m, strings)
    }))
  }
  readonly property var milestones: ({ away: nearing("away"), home: nearing("home") })
  readonly property var meetings: bug.almanac?.preview?.meetings

  Billboard { bug: page.bug }

  component Pair: PlatePair { bug: page.bug; width: page.width }

  CardPair { bug: page.bug; away: page.goalie(page.goalies.away[0]); home: page.goalie(page.goalies.home[0]) }
  Pair {
    readonly property var backups: [page.goalies.away[1], page.goalies.home[1]]
      .map(goalie => goalie ? [goalie.who, goalie.record].join("  ") : "")
    label: page.strings.t("preview.backups")
    away: backups[0]; home: backups[1]
  }
  Repeater {
    model: page.details?.hot ?? []
    delegate: CardPair {
      required property var modelData
      bug: page.bug
      away: page.hot(modelData.key, modelData.away); home: page.hot(modelData.key, modelData.home)
    }
  }

  Repeater {
    model: Math.max(page.milestones.away.length, page.milestones.home.length)
    delegate: CardPair {
      required property int index
      bug: page.bug
      away: page.milestones.away[index] ?? null; home: page.milestones.home[index] ?? null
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
    Repeater {
      model: ["season", "playoffs"].filter(type => page.meetings?.[type])
      delegate: Versus {
        required property string modelData
        readonly property var wins: page.meetings[modelData]
        bug: page.bug
        label: page.strings.t("meetings." + modelData)
        away: String(wins.away); home: String(wins.home)
        compared: true; part: wins.part
      }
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
