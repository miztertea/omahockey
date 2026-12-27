import QtQuick
import "../../data/Details.js" as Details
import "../../data/Milestones.js" as Milestones
import "../../lib/Format.js" as Format
import "../parts"

// Before the game, a part at a time: the goalies, who to watch and who's close to
// a milestone, how the teams compare and have done against each other, and where
// to see it.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  readonly property var details: bug.details
  readonly property var goalies: details?.goalies ?? { away: [], home: [] }

  spacing: bug.px(8)

  readonly property string channels: Format.channels(details?.tv ?? [], bug.locale)
  // This season's games against each other, as wins for each.
  readonly property var series: {
    const wins = [bug.away, bug.home].map(({ abbrev }) => Details.won(details?.series ?? [], abbrev))
    return { away: wins[0], home: wins[1], part: Details.part(...wins) }
  }
  readonly property var meetings: Object.assign({ series }, bug.almanac?.preview?.meetings)

  function goalie(line) {
    return line && {
      player: line.player, photo: line.photo, over: line.record, who: line.who,
      under: strings.t("preview.goalie").arg(Format.saves(line.saved)).arg(line.average.toFixed(2))
    }
  }
  // The team's best of late. One player who leads in both is there once.
  function hot(side) {
    const found = []
    const rows = details?.hot ?? []
    rows.forEach(row => {
      const best = row[side], known = found.find(({ player }) => player === best.player)
      if (known) known.keys.push(row.key)
      else found.push(Object.assign({ keys: [row.key] }, best))
    })
    const value = key => rows.find(row => row.key === key)[side].value
    return found.map(({ player, photo, who, keys }) => ({
      player, photo, who,
      over: keys.map(key => strings.t("preview." + key).arg(value(key))).join(" · "),
      under: strings.t("preview.most." + (keys.length > 1 ? "both" : keys[0]))
    }))
  }

  function nearing(side) {
    return Milestones.near(bug.almanac?.milestones ?? [], details?.id ?? "", bug[side].abbrev).map(m => ({
      player: m.player, photo: m.photo, who: m.who, over: Format.milestone(m, strings)
    }))
  }

  Billboard { bug: page.bug }

  component Title: Heading { bug: page.bug }
  component Pair: PlatePair { bug: page.bug; width: page.width }
  // A title, and under it the players of both teams it's about.
  component Players: Column {
    id: players
    property string title: ""
    property string note: ""
    required property var away
    required property var home
    width: page.width
    spacing: page.bug.px(6)
    visible: away.length + home.length > 0
    Title { text: players.title; note: players.note }
    Repeater {
      model: Math.max(players.away.length, players.home.length)
      delegate: CardPair {
        required property int index
        bug: page.bug
        away: players.away[index] ?? null; home: players.home[index] ?? null
      }
    }
  }

  Players {
    title: page.strings.t("lineups.goalies")
    note: page.strings.t("preview.thisSeason")
    away: page.goalies.away.slice(0, 1).map(page.goalie); home: page.goalies.home.slice(0, 1).map(page.goalie)
  }
  Pair {
    readonly property var backups: [page.goalies.away[1], page.goalies.home[1]]
      .map(goalie => goalie ? [goalie.who, goalie.record].join("  ") : "")
    label: page.strings.t("preview.backups")
    away: backups[0]; home: backups[1]
  }
  Players {
    title: page.strings.t("preview.watch")
    note: page.strings.t("preview.lastFive")
    away: page.hot("away"); home: page.hot("home")
  }
  Players {
    title: page.strings.t("preview.milestones")
    away: page.nearing("away"); home: page.nearing("home")
  }

  Column {
    width: parent.width
    spacing: page.bug.px(6)
    visible: outs.visible
    Title { text: page.strings.t("preview.out") }
    Pair {
      id: outs
      away: page.details?.out.away.join(", ") ?? ""; home: page.details?.out.home.join(", ") ?? ""
    }
  }

  Column {
    width: parent.width
    visible: !!page.details
    Title { text: page.strings.t("preview.compare"); note: page.strings.t("preview.ranks") }
    Item {
      width: parent.width; height: page.bug.px(32)
      visible: (page.details?.form.away.length ?? 0) > 0
      FormStrip { bug: page.bug; anchors.verticalCenter: parent.verticalCenter; results: page.details?.form.away ?? [] }
      BugText {
        bug: page.bug
        anchors.centerIn: parent
        text: page.strings.t("preview.lastTen")
        size: 18
        bold: false
        maxWidth: page.bug.px(110)
        color: "#9A9A9A"
      }
      FormStrip {
        bug: page.bug
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        results: page.details?.form.home ?? []; mirrored: true
      }
    }
    Repeater {
      model: page.details?.season ?? []
      delegate: StatRow { required property var modelData; bug: page.bug; stat: modelData }
    }
  }

  Column {
    width: parent.width
    visible: !!page.details
    Title { text: page.strings.t("preview.meetings"); note: page.strings.t("preview.wins") }
    Repeater {
      model: ["series", "season", "playoffs"].filter(type => page.meetings[type])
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

  Column {
    width: parent.width
    spacing: page.bug.px(6)
    visible: page.channels !== ""
    Title { text: page.strings.t("preview.tv") }
    Plate { bug: page.bug; width: parent.width; text: page.channels }
  }
  Notice { bug: page.bug; visible: !page.details }
}
