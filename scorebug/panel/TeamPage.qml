import QtQuick
import "../../data/Teams.js" as Teams
import "../../lib/Format.js" as Format

// All about a team: how it's expected to line up, how it compares, who leads it,
// its news, the numbers in the rafters, and everybody on it.
Column {
  id: page

  required property var bug
  required property string side
  property var lineup: null             // before a game, see Lineups.js
  signal picked(string side)
  signal opened(var what)

  readonly property var strings: bug.strings
  readonly property var half: bug[side]
  readonly property var info: Teams.find(half.abbrev)
  readonly property var team: bug.almanac?.team
  readonly property var skaters: team?.roster.filter(p => p.position !== "G") ?? []
  readonly property var goalies: team?.roster.filter(p => p.position === "G") ?? []

  function card(p, over) {
    return {
      player: p.player, team: half.abbrev, photo: p.photo, who: p.who, over,
      under: p.position === "G" ? strings.t("team.goalieLine").arg(p.wins).arg(Format.saves(p.saved))
        : strings.t("recap.points").arg(p.goals).arg(p.assists)
    }
  }
  readonly property var leaders: skaters.slice(0, 2)
    .map(p => card(p, strings.t("preview.points").arg(p.goals + p.assists)))
    .concat(goalies.slice(0, 1).map(p => card(p, strings.t("team.goalie"))))

  spacing: bug.px(8)

  TeamPick { bug: page.bug; side: page.side; onPicked: side => page.picked(side) }
  Hero {
    bug: page.bug
    team: page.half.abbrev
    over: page.info ? page.strings.t("team.division").arg(page.strings.t("division." + page.info.division)) : ""
    title: page.info?.name ?? page.half.abbrev
    under: page.half.record
  }
  Loader {
    active: page.lineup !== null
    visible: active
    width: parent.width
    sourceComponent: Lineups { bug: page.bug; side: page.side; team: page.lineup }
  }
  Loader {
    active: !!page.team
    visible: active
    width: parent.width
    sourceComponent: Column {
      spacing: page.spacing
      Part {
        title: page.strings.t("team.leaders")
        Cards { bug: page.bug; players: page.leaders }
      }
      Part {
        visible: page.team.tracked.length > 0
        title: page.strings.t("tracked.title")
        Meters {
          bug: page.bug
          stats: page.team.tracked
          noteFor: ({ rank, who }) => [page.strings.t("tracked.rank").arg(rank), who].filter(Boolean).join(" · ")
          partFor: ({ rank }) => (33 - rank) / 32
        }
      }
      Part {
        visible: page.team.news.length > 0
        title: page.strings.t("team.news")
        Row {
          id: news
          width: parent.width
          spacing: page.bug.px(8)
          Repeater {
            model: page.team.news.slice(0, 3)
            delegate: Tile {
              required property var modelData
              bug: page.bug
              width: (news.width - 2 * news.spacing) / 3
              picture: modelData.picture; title: modelData.title
              onClicked: page.opened({ story: modelData })
            }
          }
        }
      }
      Part {
        visible: page.team.retired.length > 0
        title: page.strings.t("team.rafters")
        Rafters { bug: page.bug; team: page.half; numbers: page.team.retired }
      }
      Part {
        title: page.strings.t("team.roster")
        Cards {
          bug: page.bug
          small: true
          players: page.skaters.concat(page.goalies).map(p => page.card(p,
            [p.number && "#" + p.number, p.position && page.strings.t("position.short." + p.position)]
              .filter(Boolean).join(" · ")))
        }
      }
    }
  }
  Notice { bug: page.bug; visible: !page.team }

  component Part: Section { bug: page.bug }
}
