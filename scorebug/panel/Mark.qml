import QtQuick

// One thing that happened on the ice: a goal has a gold ring, a shot is a dot,
// a miss is hollow, and a hit is a small diamond.
Rectangle {
  required property var bug
  required property string kind
  required property color team

  width: bug.px({ goal: 17, shot: 11, miss: 11, hit: 8 }[kind]); height: width
  radius: kind === "hit" ? 0 : width / 2
  rotation: kind === "hit" ? 45 : 0
  opacity: kind === "goal" ? 1 : 0.8
  color: kind === "miss" ? "transparent" : team
  border.width: kind === "goal" ? bug.px(3) : kind === "miss" ? Math.max(1, bug.px(2)) : 0
  border.color: kind === "goal" ? bug.gold : team
}
