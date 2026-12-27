import QtQuick
import "../../lib/Format.js" as Format

// After the game: the result, its three stars, and the highlights.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  readonly property var details: bug.details
  readonly property var stars: details?.stars ?? []
  signal opened(var what)

  spacing: bug.px(10)

  Billboard { bug: page.bug }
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
