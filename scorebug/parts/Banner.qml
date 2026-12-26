import QtQuick
import "../../data/Teams.js" as Teams

// GOAL! or the win banner, sliding over a team's part of the scorebug.
Item {
  id: banner

  required property var bug
  required property var team
  property bool brief: false            // no room for the team's name
  property real leftRadius: 0
  property real rightRadius: 0

  readonly property bool goal: team.scoring
  readonly property var timing: goal ? bug.goalBanner : bug.winBanner
  readonly property color fill: goal ? team.accent : team.primary
  readonly property bool slim: height < 40 * bug.unit

  clip: true
  visible: team.scoring || team.winning

  Rectangle {
    width: parent.width; height: parent.height
    x: (banner.team.isHome ? -1 : 1) * (1 - banner.timing.reveal) * width
    color: banner.fill
    topLeftRadius: banner.leftRadius; bottomLeftRadius: banner.leftRadius
    topRightRadius: banner.rightRadius; bottomRightRadius: banner.rightRadius

    Rectangle {
      readonly property real inset: banner.bug.px(banner.slim ? 2 : 4)
      anchors.fill: parent
      anchors.margins: inset
      color: "transparent"
      border.color: banner.goal ? "#FFFFFF" : banner.bug.gold
      border.width: Math.max(1, banner.bug.px(banner.slim ? 2 : 3))
      topLeftRadius: Math.max(banner.bug.px(3), banner.leftRadius - inset); bottomLeftRadius: topLeftRadius
      topRightRadius: Math.max(banner.bug.px(3), banner.rightRadius - inset); bottomRightRadius: topRightRadius
      opacity: banner.goal ? 0.85 : 1
    }
    BugText {
      bug: banner.bug
      anchors.centerIn: parent
      text: banner.goal ? banner.bug.strings.t("goal")
        : banner.brief ? banner.bug.strings.t("winBrief") : banner.bug.winText
      color: Teams.textOn(banner.fill)
      size: Math.min(banner.goal ? 46 : 40, banner.height / banner.bug.unit * 0.9)
      scale: fitted * banner.timing.pulse
      maxWidth: parent.width - banner.bug.px(banner.brief ? 14 : 26)
    }
  }
}
