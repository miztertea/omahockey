import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/Skins.js" as Skins

// A series on the bracket: both teams, one over the other.
Item {
  id: matchup

  required property real unit
  required property var sides
  property bool named: false
  property bool guessing: false
  property bool ours: false
  property color accent: Commons.Color.accent
  property bool lit: false              // the latest game was one of these
  signal clicked()

  activeFocusOnTab: mouse.enabled
  Keys.onSpacePressed: clicked()
  Keys.onReturnPressed: clicked()

  readonly property bool eyed: mouse.containsMouse || activeFocus
  scale: eyed && mouse.enabled ? 1.03 : 1
  Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }

  Repeater {
    model: 2
    delegate: TeamBar {
      required property int index
      unit: matchup.unit
      side: matchup.sides[index]
      named: matchup.named
      lock: matchup.guessing && side.locked
      y: index * (matchup.height + gap) / 2
      readonly property real gap: Math.max(1, Math.round(2 * unit))
      width: matchup.width; height: (matchup.height - gap) / 2
    }
  }
  Rectangle {
    anchors { fill: parent; margins: -Math.max(1, Math.round(2 * matchup.unit)) }
    visible: matchup.lit || matchup.ours || matchup.eyed
    color: "transparent"
    border.width: Math.max(1, Math.round((matchup.lit ? 2.5 : 1.5) * matchup.unit))
    border.color: matchup.lit ? Skins.GOLD : matchup.eyed ? Commons.Color.popups.text : matchup.accent
  }
  ClickArea {
    id: mouse
    enabled: matchup.sides.every(side => side.team && side.playing)
    onClicked: { matchup.forceActiveFocus(); matchup.clicked() }
  }
}
