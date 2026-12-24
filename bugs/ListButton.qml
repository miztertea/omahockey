import QtQuick
import qs.Commons

// The end of the strip: how many games there are, and the list of them.
// ScoreBug takes the clicks.
Rectangle {
  id: button
  required property var bug
  property bool flat: false             // side by side, for a low strip
  property color fill: bug.dark
  property color hover: "#2C2C2C"
  property color ink: "#FFFFFF"
  property color dim: "#BDBDBD"
  property color alert: bug.gold
  property real size: 24
  property real rounding: Math.round(8 * bug.u)
  visible: bug.hasList
  width: Math.round(40 * bug.u)
  topRightRadius: rounding; bottomRightRadius: rounding
  color: bug.listHover || bug.listOpen ? hover : fill
  Grid {
    anchors.centerIn: parent
    columns: button.flat ? 2 : 1
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
    BugText { bug: button.bug; text: String(button.bug.board.length); size: button.size; color: button.bug.listAlert ? button.alert : button.ink }
    BugText { bug: button.bug; text: button.bug.listOpen ? "\u{F0143}" : "\u{F0140}"; size: button.size; color: button.bug.listAlert ? button.alert : button.dim }
  }
  SequentialAnimation on opacity {
    running: button.bug.listAlert && button.bug.hasList
    loops: 6
    alwaysRunToEnd: true
    NumberAnimation { to: 0.45; duration: Style.duration(280); easing.type: Easing.InOutSine }
    NumberAnimation { to: 1; duration: Style.duration(280); easing.type: Easing.InOutSine }
  }
}
