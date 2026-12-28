import QtQuick
import "../../data/Details.js" as Details
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// A goal: who scored and who set it up, when, and the score it made it.
Rectangle {
  id: row

  required property var bug
  required property var goal            // see Linescore.goals
  readonly property bool hasClip: !!bug.details?.clips[Details.goalKey(goal)]
  signal clicked()

  width: parent.width; height: bug.px(48)
  color: Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.18 : 0.07)

  Photo {
    id: photo
    width: row.bug.px(54); height: parent.height
    bug: row.bug
    team: row.goal.team; photo: row.goal.photo
  }
  Column {
    anchors { left: photo.right; leftMargin: row.bug.px(10); right: play.left; rightMargin: row.bug.px(8) }
    anchors.verticalCenter: parent.verticalCenter
    component Line: BugText { bug: row.bug; width: parent.width; elide: Text.ElideRight }
    Line {
      text: [row.goal.number && "#" + row.goal.number, row.goal.who].filter(Boolean).join("  ")
      size: 22
      color: "#FFFFFF"
    }
    Line {
      text: [row.bug.strings.t("scored." + row.goal.what), row.goal.assists.length
        ? row.bug.strings.t("goal.assists").arg(row.goal.assists.map(({ who }) => who).join(", ")) : ""]
        .filter(Boolean).join(" · ")
      size: 18
      bold: false
      color: "#B0B0B0"
    }
  }
  component End: BugText {
    bug: row.bug
    anchors.verticalCenter: parent.verticalCenter
    horizontalAlignment: Text.AlignRight
  }
  End { id: play; anchors.right: time.left; text: row.hasClip ? "▶" : ""; size: 21; color: row.bug.gold }
  End {
    id: time
    anchors.right: score.left
    width: row.bug.px(88)
    text: Format.goalTime(row.goal, row.bug.strings)
    size: 19
    bold: false
    color: "#D8D8D8"
  }
  End {
    id: score
    anchors { right: parent.right; rightMargin: row.bug.px(12) }
    width: row.bug.px(62)
    text: row.goal.score.join("–")
    size: 29
    color: "#FFFFFF"
  }
  ClickArea { id: mouse; onClicked: row.clicked() }
}
