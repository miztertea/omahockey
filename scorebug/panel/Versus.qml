import QtQuick
import "../../data/Teams.js" as Teams
import "../parts"

// Something about both teams: the away one's on the left, the home one's on the
// right, and how the two compare in a bar underneath.
Item {
  id: row

  required property var bug
  property string label: ""
  property string away: ""
  property string home: ""
  property bool compared: false         // with the bar
  property real part: -1                // the away team's of the whole, or -1 when there's nothing yet

  width: parent.width; height: bug.px(compared ? 36 : 28)

  component Words: BugText {
    bug: row.bug
    height: row.bug.px(28)
    verticalAlignment: Text.AlignVCenter
    size: 21
    color: "#FFFFFF"
    elide: Text.ElideRight
    width: (row.width - name.width) / 2 - row.bug.px(10)
  }
  Words { text: row.away }
  Words { anchors.right: parent.right; text: row.home; horizontalAlignment: Text.AlignRight }
  BugText {
    id: name
    bug: row.bug
    anchors.horizontalCenter: parent.horizontalCenter
    height: row.bug.px(28)
    verticalAlignment: Text.AlignVCenter
    text: row.label
    size: 18
    bold: false
    color: "#9A9A9A"
  }

  // A color that would be lost on the panel gives way to the team's other one.
  function shown({ primary, accent }) {
    return !Teams.isDark(primary) ? primary : !Teams.isDark(accent) ? accent : Qt.lighter(primary, 2)
  }
  // Teams in the same color still have a gap between them.
  component Bar: Rectangle {
    y: row.bug.px(29); height: row.bug.px(4); radius: height / 2
    visible: row.compared && row.part >= 0
  }
  Bar { visible: row.compared && row.part < 0; width: row.width; color: Qt.rgba(1, 1, 1, 0.15) }
  Bar { width: Math.max(0, row.width * row.part - row.bug.px(2)); color: row.shown(row.bug.away) }
  Bar {
    anchors.right: parent.right
    width: Math.max(0, row.width * (1 - row.part) - row.bug.px(2))
    color: row.shown(row.bug.home)
  }
}
