import QtQuick
import "../../data/Linescore.js" as Linescore
import "../../lib/Format.js" as Format

// The game so far, or how it went: the score by period, the stars and the
// highlights once it's over, every goal, and the penalties.
Column {
  id: page

  required property var bug
  signal opened(var what)

  // The last there was: the scorebug's goes first when they close.
  readonly property var kept: ({})
  readonly property var game: bug.game ? kept.game = bug.game : kept.game
  readonly property var strings: bug.strings
  readonly property var details: bug.details
  readonly property var stars: bug.ended ? details?.stars ?? [] : []
  // Only replaced when something in them has changed, not at every reading.
  readonly property string goalsKey: JSON.stringify(Linescore.goals(game).reverse())
  readonly property string penaltiesKey:
    JSON.stringify(game.events.filter(({ kind }) => kind === "penalty").reverse())
  readonly property var goals: JSON.parse(goalsKey)
  readonly property var penalties: JSON.parse(penaltiesKey)
  // The scores are in first, and don't say who.
  readonly property bool waiting: game.feed === "scores"

  spacing: bug.px(8)

  ScoreTable { bug: page.bug; game: page.game; width: parent.width }

  Section {
    bug: page.bug
    visible: page.bug.ended
    title: page.strings.t("panel.stars")
    Cards {
      bug: page.bug
      visible: page.stars.length > 0
      players: page.stars.map((star, i) => ({
        player: star.player, team: star.team, photo: star.photo, who: star.who, over: "★".repeat(i + 1),
        under: star.goalie ? page.strings.t("recap.saved").arg(Format.saves(star.saved))
          : page.strings.t("recap.points").arg(star.goals).arg(star.assists)
      }))
    }
    Row {
      visible: children.some(child => child.video)
      spacing: page.bug.px(8)
      component Video: Pill {
        property string video: ""
        required property string title
        bug: page.bug
        visible: video !== ""
        text: "▶  " + title
        onClicked: page.opened({ video, title })
      }
      Video { video: page.details?.recap ?? ""; title: page.strings.t("recap.short") }
      Video { video: page.details?.condensed ?? ""; title: page.strings.t("recap.condensed") }
    }
    Notice {
      bug: page.bug
      visible: !page.stars.length && !page.details?.recap
      text: page.strings.t(page.details ? "recap.none" : "panel.loading")
    }
  }
  Section {
    bug: page.bug
    title: page.strings.t("mark.goal")
    Repeater {
      model: page.goals
      delegate: GoalRow {
        required property var modelData
        bug: page.bug
        goal: modelData
        onClicked: page.opened({ goal })
      }
    }
    Notice {
      bug: page.bug
      visible: !page.goals.length
      text: page.strings.t(page.waiting ? "panel.loading" : "panel.noGoals")
    }
  }
  Section {
    readonly property var powerPlay: page.details?.stats.find(({ key }) => key === "powerPlay")
    bug: page.bug
    visible: !page.waiting
    title: page.strings.t("panel.penalties")
    note: powerPlay ? [page.strings.t("stat.powerPlay"), page.bug.away.abbrev, powerPlay.away, "·",
      page.bug.home.abbrev, powerPlay.home].join(" ") : ""
    Repeater {
      model: page.penalties
      delegate: PenaltyRow { required property var modelData; bug: page.bug; penalty: modelData }
    }
    Notice { bug: page.bug; visible: !page.penalties.length; text: page.strings.t("panel.noPenalties") }
  }
}
