import QtQuick
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// One goal: its clip, or a word about when, who scored, and who set it up.
Column {
  id: card

  required property var bug
  required property var goal            // see Linescore.goals
  property string video: ""             // the league's number for its clip, if it's up
  property real room: 0
  readonly property var strings: bug.strings
  readonly property real clipRoom: room - scorer.height - (helpers.visible ? helpers.height + spacing : 0) - spacing
  // Hours after it began, one that isn't there isn't coming.
  readonly property bool tooLate: bug.ended && bug.game.start > 0 && bug.now - bug.game.start > 8 * 3600000

  spacing: bug.px(8)

  Loader {
    active: card.video !== ""
    visible: active
    width: parent.width
    sourceComponent: Clip {
      bug: card.bug
      video: card.video
      room: card.clipRoom
    }
  }
  // As large as the clip, which then comes in its place.
  Rectangle {
    visible: card.video === ""
    width: parent.width; height: Math.round(Math.min(width * 9 / 16, card.clipRoom))
    radius: card.bug.px(4)
    color: "#0C0C0C"
    clip: true
    Logo {
      anchors.centerIn: parent
      height: parent.height * 1.1; width: height * 1.5
      source: card.bug.kitFor(card.goal.team).logo
      opacity: 0.1
    }
    Column {
      anchors.centerIn: parent
      spacing: card.bug.px(6)
      component Line: BugText {
        bug: card.bug
        width: card.width - card.bug.px(24)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
      }
      Line { text: "\u{F0567}"; size: 48; color: card.tooLate ? "#B0B0B0" : card.bug.gold }
      Line {
        text: card.strings.t(!card.bug.details ? "panel.loading" : card.tooLate ? "goal.noVideo" : "goal.pending")
        size: 24
        color: "#FFFFFF"
      }
      Line {
        visible: !!card.bug.details && !card.tooLate
        text: card.strings.t("goal.pendingWhy")
        size: 18
        bold: false
        color: "#B0B0B0"
      }
    }
  }
  Hero {
    id: scorer
    bug: card.bug
    team: card.goal.team; photo: card.goal.photo
    over: [card.strings.t("scored." + card.goal.what), Format.goalTime(card.goal, card.strings)].join(" · ")
    title: [card.goal.first, card.goal.who].filter(Boolean).join(" ")
    under: [card.goal.total ? card.strings.t("goal.total").arg(card.goal.total) : "",
      card.goal.assists.length ? "" : card.strings.t("goal.alone"),
      card.strings.t("goal.score")
        .arg([card.bug.away.abbrev, card.goal.score.join("–"), card.bug.home.abbrev].join(" "))]
      .filter(Boolean).join(" · ")
    clickable: card.goal.player !== ""
    onPointedAtChanged: card.bug.playerHinted(pointedAt ? card.goal.player : "")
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
