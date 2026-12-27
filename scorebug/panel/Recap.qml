import QtQuick
import "../../lib/Format.js" as Format
import "../parts"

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
  Row {
    id: cards
    width: parent.width
    spacing: page.bug.px(8)
    visible: page.stars.length > 0
    Repeater {
      model: page.stars
      delegate: PlayerCard {
        required property var modelData
        required property int index
        bug: page.bug
        width: (cards.width - 2 * cards.spacing) / 3
        player: modelData.player; team: modelData.team; photo: modelData.photo
        over: "★".repeat(index + 1)
        who: modelData.who
        under: modelData.goalie ? page.strings.t("recap.saved").arg(Format.saves(modelData.saved))
          : page.strings.t("recap.points").arg(modelData.goals).arg(modelData.assists)
      }
    }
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
  BugText {
    bug: page.bug
    visible: !page.stars.length && !page.details?.recap
    text: page.strings.t(page.details ? "recap.none" : "panel.loading")
    size: 20
    bold: false
    color: "#9A9A9A"
  }
}
