import QtQuick
import "../../data/Details.js" as Details
import "../../lib/Format.js" as Format
import "../parts"

// The game's goals and penalties, newest first. A goal opens, and for a penalty
// the player who took it.
RowList {
  id: list

  signal opened(var goal)

  rowH: bug.px(48)
  spacing: bug.px(5)
  // Only replaced when something in it has changed, so a new reading doesn't
  // lose where you've scrolled to.
  readonly property string eventsKey: JSON.stringify(bug.shownId ? bug.game.events : [])
  model: JSON.parse(eventsKey).reverse()
  delegate: EventRow { width: list.rowW }

  BugText {
    bug: list.bug
    visible: list.count === 0
    height: list.rowH
    verticalAlignment: Text.AlignVCenter
    text: list.bug.strings.t("noEvents")
    color: "#9A9A9A"
    size: 20
    bold: false
  }

  component EventRow: Rectangle {
    id: row
    required property var modelData
    readonly property bool isGoal: modelData.kind === "goal"
    height: list.rowH
    radius: list.bug.px(6)
    // Goals stand out from the rest.
    color: Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.2 : isGoal ? 0.12 : 0.05)

    MouseArea {
      id: mouse
      anchors.fill: parent
      enabled: row.isGoal || row.modelData.player !== ""
      hoverEnabled: true
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: row.isGoal ? list.opened(row.modelData) : list.bug.playerAsked(row.modelData.player)
    }
    Photo {
      id: photo
      x: list.bug.px(4)
      anchors.verticalCenter: parent.verticalCenter
      width: height; height: parent.height - 2 * x
      radius: list.bug.px(4)
      bug: list.bug
      team: row.modelData.team; photo: row.modelData.photo
    }
    Column {
      anchors { left: photo.right; leftMargin: list.bug.px(10); right: end.left; rightMargin: list.bug.px(8) }
      anchors.verticalCenter: parent.verticalCenter
      Line {
        text: [row.modelData.number && "#" + row.modelData.number, row.modelData.who].filter(Boolean).join("  ")
        size: 21
        color: "#FFFFFF"
      }
      Line {
        text: [row.modelData.what, row.isGoal && row.modelData.assists.length
          ? list.bug.strings.t("goal.assists").arg(row.modelData.assists.map(a => a.who).join(", ")) : ""]
          .filter(Boolean).join(" · ")
        size: 18
        bold: false
        color: row.isGoal ? list.bug.gold : "#9A9A9A"
      }
    }
    // When, and minutes for a penalty, or for a goal whether there's a clip.
    Row {
      id: end
      anchors { right: parent.right; rightMargin: list.bug.px(10); verticalCenter: parent.verticalCenter }
      spacing: list.bug.px(10)
      Rectangle {
        visible: !row.isGoal
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(list.bug.px(56), length.width + list.bug.px(12)); height: list.bug.px(21)
        radius: list.bug.px(3)
        color: "transparent"
        border.color: list.bug.amber
        border.width: Math.max(1, list.bug.px(1.5))
        BugText {
          id: length
          bug: list.bug
          anchors.centerIn: parent
          text: list.bug.strings.t(row.modelData.major ? "major" : "minor").arg(row.modelData.mins)
          color: list.bug.amber
          size: 16
        }
      }
      BugText {
        bug: list.bug
        visible: row.isGoal
        anchors.verticalCenter: parent.verticalCenter
        text: list.bug.details?.clips[Details.goalKey(row.modelData)] ? "▶" : "›"
        color: list.bug.gold
        size: 22
      }
      BugText {
        bug: list.bug
        anchors.verticalCenter: parent.verticalCenter
        width: list.bug.px(86)
        horizontalAlignment: Text.AlignRight
        text: Format.period(row.modelData, list.bug.strings) + " " + row.modelData.time.replace(/^0/, "")
        size: 20
        color: "#D8D8D8"
      }
    }
  }

  // Elided when it runs long, where BugText would shrink.
  component Line: BugText { bug: list.bug; width: parent.width; elide: Text.ElideRight }
}
