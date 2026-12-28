import QtQuick
import "../../data/Teams.js" as Teams
import "../parts"

// One thing that happened on the ice: a goal has a gold ring and the scorer's
// number, a shot is a dot, a miss is hollow, and a hit is a small diamond.
// Pointing at it says who and when.
Item {
  id: mark

  required property var bug
  required property string kind
  required property color team
  property string number: ""
  property string label: ""
  property bool lit: false              // pointed at elsewhere
  readonly property bool told: hover.hovered || lit

  width: bug.px({ goal: 24, shot: 12, miss: 12, hit: 8 }[kind]); height: width
  scale: lit ? 1.5 : 1
  z: told ? 2 : kind === "goal" ? 1 : 0

  // A soft edge, to lift it off the ice.
  Rectangle {
    anchors.centerIn: parent
    width: parent.width + mark.bug.px(3); height: width
    radius: width / 2
    visible: mark.kind === "goal" || mark.kind === "shot"
    color: Qt.rgba(0, 0, 0, 0.25)
  }
  Rectangle {
    anchors.fill: parent
    radius: mark.kind === "hit" ? 0 : width / 2
    rotation: mark.kind === "hit" ? 45 : 0
    color: mark.kind === "miss" ? "transparent" : mark.team
    border.width: Math.max(1, mark.bug.px({ goal: 3, shot: 1, miss: 2.5, hit: 0 }[mark.kind]))
    border.color: mark.kind === "goal" ? mark.bug.gold : mark.kind === "shot" ? "#FFFFFF" : mark.team
    BugText {
      bug: mark.bug
      anchors.centerIn: parent
      visible: mark.kind === "goal"
      text: mark.number
      size: 16
      color: Teams.textOn(mark.team)
    }
  }

  HoverHandler { id: hover; enabled: mark.label !== "" }
  Rectangle {
    readonly property real gap: mark.bug.px(5)
    visible: mark.told
    scale: 1 / mark.scale
    // On the rink, whichever edge the mark is near.
    x: Math.max(-mark.x, Math.min(mark.parent.width - mark.x - width, (mark.width - width) / 2))
    y: mark.y > height + gap ? -height - gap : mark.height + gap
    width: words.implicitWidth + mark.bug.px(16); height: mark.bug.px(24)
    radius: mark.bug.px(4)
    color: mark.bug.dark
    BugText { id: words; bug: mark.bug; anchors.centerIn: parent; text: mark.label; size: 18; color: "#FFFFFF" }
  }
}
