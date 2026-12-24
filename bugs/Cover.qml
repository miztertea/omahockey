import QtQuick
import qs.Commons
import "../Model.js" as Model

// GOAL! or the win banner, sliding over a team's part of the scorebug. The
// timing is ScoreBug's.
Item {
  id: cover
  required property var bug
  property string side: "away"
  property bool brief: false            // no room for the team's name
  property real leftRadius: 0
  property real rightRadius: 0
  readonly property bool home: side === "home"
  readonly property bool goal: bug.goalOn && bug.goalSide === side
  readonly property bool win: !goal && bug.winOn && bug.winSide === side
  readonly property var team: home ? bug.homeColors : bug.awayColors
  readonly property color fill: goal ? team.a : team.p
  readonly property real reveal: goal ? bug.goalReveal : bug.winReveal
  readonly property real u: bug.u
  clip: true
  visible: goal || win
  Rectangle {
    width: parent.width; height: parent.height
    x: (cover.home ? -1 : 1) * (1 - cover.reveal) * width
    color: cover.fill
    topLeftRadius: cover.leftRadius; bottomLeftRadius: cover.leftRadius
    topRightRadius: cover.rightRadius; bottomRightRadius: cover.rightRadius
    Rectangle {
      anchors.fill: parent
      anchors.margins: Math.round((cover.height < 40 * cover.u ? 2 : 4) * cover.u)
      color: "transparent"
      border.color: cover.goal ? "#FFFFFF" : cover.bug.gold
      border.width: Math.max(1, Math.round((cover.height < 40 * cover.u ? 2 : 3) * cover.u))
      topLeftRadius: Math.max(Math.round(3 * cover.u), cover.leftRadius - anchors.margins); bottomLeftRadius: topLeftRadius
      topRightRadius: Math.max(Math.round(3 * cover.u), cover.rightRadius - anchors.margins); bottomRightRadius: topRightRadius
      opacity: cover.goal ? 0.85 : 1
    }
    BugText {
      bug: cover.bug
      anchors.centerIn: parent
      text: cover.goal ? cover.bug.t("goal") : cover.brief ? cover.bug.t("winBrief") : cover.bug.winText
      color: Model.textOn(String(cover.fill))
      size: Math.min(cover.goal ? 46 : 40, cover.height / cover.u * 0.9)
      scale: Math.min(1, (parent.width - Math.round((cover.brief ? 14 : 26) * cover.u)) / Math.max(1, implicitWidth))
        * (cover.goal ? cover.bug.goalPulse : cover.bug.winPulse)
    }
  }
}
