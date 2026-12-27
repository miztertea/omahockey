import QtQuick
import qs.Commons as Commons
import "../../data/Details.js" as Details
import "../../lib/Format.js" as Format
import "../parts"

// Before the game: who's in goal, who's out, how it's been going, and where to
// watch.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  readonly property var details: bug.details

  function percent(share) {
    return share < 0 ? "" : strings.t("percent").arg(Commons.I18n.formatNumber(share * 100, 1))
  }
  function goalie(line) {
    return line ? [line.who, line.record, Format.saves(line.saved)].filter(Boolean).join("  ") : ""
  }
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

  Matchup { bug: page.bug }
  Repeater {
    model: page.details ? Math.max(page.details.goalies.away.length, page.details.goalies.home.length) : 0
    delegate: Versus {
      required property int index
      bug: page.bug
      label: index === 0 ? page.strings.t("preview.goalies") : ""
      away: page.goalie(page.details?.goalies.away[index]); home: page.goalie(page.details?.goalies.home[index])
    }
  }
  component Line: Versus { bug: page.bug; visible: away !== "" || home !== "" }
  Line {
    label: page.strings.t("preview.lastTen")
    away: page.details?.lastTen.away ?? ""; home: page.details?.lastTen.home ?? ""
  }
  Line {
    label: page.strings.t("preview.powerPlay")
    away: page.percent(page.details?.powerPlay.away ?? -1); home: page.percent(page.details?.powerPlay.home ?? -1)
  }
  Line {
    label: page.strings.t("preview.penaltyKill")
    away: page.percent(page.details?.penaltyKill.away ?? -1)
    home: page.percent(page.details?.penaltyKill.home ?? -1)
  }
  Line {
    label: page.strings.t("preview.out")
    away: page.details?.out.away.join(", ") ?? ""; home: page.details?.out.home.join(", ") ?? ""
  }

  component Note: Row {
    id: note
    property string label: ""
    property string text: ""
    visible: text !== ""
    height: page.bug.px(26)
    spacing: page.bug.px(10)
    NoteText { width: page.bug.px(110); text: note.label; color: "#9A9A9A" }
    NoteText { width: page.width - x; text: note.text; color: "#FFFFFF"; elide: Text.ElideRight }
  }
  component NoteText: BugText {
    bug: page.bug
    height: parent.height
    verticalAlignment: Text.AlignVCenter
    size: 19
    bold: false
  }
  Item { width: 1; height: page.bug.px(6) }
  Note { label: page.strings.t("preview.series"); text: page.series }
  Note { label: page.strings.t("preview.tv"); text: page.channels }
  Note { label: page.strings.t("preview.referees"); text: page.details?.referees.join(", ") ?? "" }
  BugText {
    bug: page.bug
    visible: !page.details
    text: page.strings.t("panel.loading")
    size: 20
    bold: false
    color: "#9A9A9A"
  }
}
