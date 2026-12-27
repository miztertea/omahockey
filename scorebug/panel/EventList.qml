import QtQuick
import "../../data/Details.js" as Details
import "../../data/Teams.js" as Teams
import "../../lib/Format.js" as Format
import "../parts"

// The game's goals and penalties, newest first, as a table without lines. A
// goal opens.
RowList {
  id: list

  signal opened(var goal)

  rowH: bug.px(26)
  spacing: bug.px(2)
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

  // Columns of a fixed width, so every row lines up.
  component EventRow: Item {
    id: row
    required property var modelData
    required property int index
    readonly property bool isGoal: modelData.kind === "goal"
    height: list.rowH

    // The latest one has a frame.
    Rectangle {
      anchors.fill: parent
      visible: row.index === 0 || mouse.containsMouse
      radius: list.bug.px(4)
      color: Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.2 : 0.11)
      border.color: "#FFFFFF"
      border.width: row.index === 0 ? 1 : 0
    }
    MouseArea {
      id: mouse
      anchors.fill: parent
      enabled: row.isGoal
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: list.opened(row.modelData)
    }

    Row {
      id: cells
      anchors.fill: parent
      anchors.leftMargin: list.bug.px(6); anchors.rightMargin: list.bug.px(6)
      spacing: list.bug.px(8)

      Cell { units: 34; text: Format.period(row.modelData, list.bug.strings) }
      Cell { units: 46; text: row.modelData.time.replace(/^0/, ""); horizontalAlignment: Text.AlignRight }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: list.bug.px(42); height: list.bug.px(19)
        radius: list.bug.px(3)
        color: list.bug.kitFor(row.modelData.team).primary
        border.color: Qt.lighter(color, 1.6)
        border.width: Teams.isDark(color) ? 1 : 0
        BugText {
          bug: list.bug
          anchors.centerIn: parent
          text: row.modelData.team
          color: Teams.textOn(parent.color)
          size: 17
        }
      }
      Cell {
        units: 34
        text: row.modelData.number ? "#" + row.modelData.number : ""
        horizontalAlignment: Text.AlignRight
      }
      Cell { units: 104; text: row.modelData.who; color: "#FFFFFF"; font.weight: Font.DemiBold }
      Cell {
        width: cells.width - x - cells.spacing - end.width
        text: row.modelData.what
        color: row.isGoal ? list.bug.gold : "#D8D8D8"
        font.weight: row.isGoal ? Font.DemiBold : Font.Normal
      }
      // Minutes for a penalty, and for a goal whether there's a clip.
      Item {
        id: end
        anchors.verticalCenter: parent.verticalCenter
        width: list.bug.px(58); height: list.bug.px(19)
        BugText {
          bug: list.bug
          anchors { right: parent.right; rightMargin: list.bug.px(6); verticalCenter: parent.verticalCenter }
          visible: row.isGoal
          text: list.bug.details?.clips[Details.goalKey(row.modelData)] ? "▶" : "›"
          color: list.bug.gold
          size: 20
        }
        Rectangle {
          visible: !row.isGoal
          anchors.right: parent.right
          width: Math.max(list.bug.px(56), length.width + list.bug.px(12)); height: parent.height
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
      }
    }
  }

  // Elided when it runs long, where BugText would shrink.
  component Cell: BugText {
    property real units: 0
    bug: list.bug
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width: list.bug.px(units)
    elide: Text.ElideRight
    color: "#9A9A9A"
    size: 20
    bold: false
  }
}
