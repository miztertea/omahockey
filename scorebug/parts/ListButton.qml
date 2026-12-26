import QtQuick
import qs.Commons

// The end of the strip: how many games there are, and the way to the list of
// them. ScoreBug takes the clicks.
Rectangle {
  id: button

  required property var bug
  property bool flat: false             // side by side, for a low strip
  property real size: 24
  property real corner: bug.px(8)
  property color fill: bug.dark
  property color hoverFill: "#2C2C2C"
  property color textColor: "#FFFFFF"
  property color dimColor: "#BDBDBD"
  property color alertColor: bug.gold

  visible: bug.hasList
  width: bug.px(40)
  topRightRadius: corner; bottomRightRadius: corner
  color: bug.listHovered || bug.listOpen ? hoverFill : fill

  Grid {
    anchors.centerIn: parent
    columns: button.flat ? 2 : 1
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
    BugText {
      bug: button.bug
      text: String(button.bug.board.length)
      size: button.size
      color: button.bug.listAlert ? button.alertColor : button.textColor
    }
    BugText {
      bug: button.bug
      text: button.bug.listOpen ? "\u{F0143}" : "\u{F0140}"     // chevron up, down
      size: button.size
      color: button.bug.listAlert ? button.alertColor : button.dimColor
    }
  }

  SequentialAnimation on opacity {
    running: button.bug.listAlert && button.bug.hasList
    loops: 6
    alwaysRunToEnd: true
    NumberAnimation { to: 0.45; duration: Style.duration(280); easing.type: Easing.InOutSine }
    NumberAnimation { to: 1; duration: Style.duration(280); easing.type: Easing.InOutSine }
  }
}
