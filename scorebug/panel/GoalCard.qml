import QtQuick
import "../../lib/Format.js" as Format

// One goal: the clip once the league has it up, who scored, and who set it up.
Column {
  id: card

  required property var bug
  required property var goal            // see Events.js
  property string video: ""             // the league's number for its clip, if it's up
  property real room: 0
  readonly property var strings: bug.strings

  spacing: bug.px(8)

  Loader {
    active: card.video !== ""
    visible: active
    width: parent.width
    sourceComponent: Clip {
      bug: card.bug
      video: card.video
      room: card.room - scorer.height - helpers.height - 2 * card.spacing
    }
  }
  Hero {
    id: scorer
    bug: card.bug
    team: card.goal.team; photo: card.goal.photo
    over: [card.goal.what, Format.period(card.goal, card.strings) + " " + card.goal.time.replace(/^0/, "")].join(" · ")
    title: [card.goal.first, card.goal.who].filter(Boolean).join(" ")
    under: [card.goal.total ? card.strings.t("goal.total").arg(card.goal.total) : "",
      card.goal.assists.length ? "" : card.strings.t("goal.alone"), card.video ? "" : card.strings.t("goal.noClip")]
      .filter(Boolean).join(" · ")
    clickable: card.goal.player !== ""
    onClicked: card.bug.playerAsked(card.goal.player)
  }
  Cards {
    id: helpers
    bug: card.bug
    visible: card.goal.assists.length > 0
    small: true
    columns: 2
    players: card.goal.assists.map(({ player, who, photo }) =>
      ({ player, who, photo, team: card.goal.team, over: card.strings.t("goal.assist") }))
  }
}
