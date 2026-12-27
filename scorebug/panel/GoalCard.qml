import QtQuick
import "../../data/Details.js" as Details
import "../../lib/Format.js" as Format
import "../parts"

// One goal: the clip once the league has it up, who scored, and who set it up.
Column {
  id: card

  required property var bug
  required property var goal            // see Events.js
  property real room: 0
  readonly property var strings: bug.strings
  readonly property string video: bug.details?.clips[Details.goalKey(goal)] ?? ""

  spacing: bug.px(8)

  Loader {
    active: card.video !== ""
    visible: active
    width: parent.width
    sourceComponent: Clip { bug: card.bug; video: card.video; room: card.room - caption.height - card.spacing }
  }
  Item {
    id: caption
    width: parent.width; height: card.bug.px(72)
    Photo {
      id: photo
      width: parent.height; height: width
      bug: card.bug
      team: card.goal.team; photo: card.goal.photo
    }
    Column {
      anchors.left: photo.right; anchors.leftMargin: card.bug.px(12)
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      BugText {
        bug: card.bug
        text: [card.goal.first, card.goal.who].filter(Boolean).join(" ")
        size: 26
        color: "#FFFFFF"
      }
      BugText {
        bug: card.bug
        text: [card.goal.what, card.goal.total ? card.strings.t("goal.total").arg(card.goal.total) : "",
          Format.period(card.goal, card.strings) + " " + card.goal.time.replace(/^0/, "")].filter(Boolean).join(" · ")
        size: 19
        color: card.bug.gold
      }
      BugText {
        bug: card.bug
        text: [card.goal.assists.length ? card.strings.t("goal.assists").arg(card.goal.assists.join(", "))
          : card.strings.t("goal.alone"), card.video ? "" : card.strings.t("goal.noClip")].filter(Boolean).join(" · ")
        size: 19
        bold: false
        color: "#BDBDBD"
      }
    }
  }
}
