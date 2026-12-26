import QtQuick
import "../../data/Teams.js" as Teams
import "../../lib"
import "../../lib/Format.js" as Format

// The game's goals and penalties, newest first, as a table without lines.
DropPanel {
  id: tray

  readonly property real sidePad: bug.px(12)
  // Slides out from the strip.
  property real back: shown ? 0 : 1
  Behavior on back { EaseOut {} }

  width: Math.max(bug.stripItem.width, bug.px(620))
  height: list.height + 2 * pad
  transform: Translate { y: (tray.bug.low ? 1 : -1) * tray.back * tray.pad }

  // Only replaced when something in it has changed, so a new reading doesn't
  // lose where you've scrolled to.
  readonly property string eventsKey: JSON.stringify(bug.shownId ? bug.game.events : [])
  readonly property var events: JSON.parse(eventsKey).reverse()
  onShownChanged: if (shown) list.positionViewAtBeginning()
  // Clicking it closes it.
  onClicked: if (bug.clickable) bug.clicked()

  ListView {
    id: list
    readonly property real rowH: tray.bug.px(26)
    readonly property int rows: tray.rowsFor(count, rowH, spacing)
    readonly property bool scrolls: count > rows
    x: tray.sidePad; y: tray.pad
    width: tray.width - 2 * tray.sidePad
    // One row to say there's nothing.
    height: Math.max(1, rows) * rowH + Math.max(0, rows - 1) * spacing
    spacing: tray.bug.px(2)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: tray.events
    delegate: EventRow { width: list.width - (list.scrolls ? tray.bug.px(12) : 0) }
  }
  ScrollMark { bug: tray.bug; view: list; visible: list.scrolls }

  BugText {
    bug: tray.bug
    visible: tray.events.length === 0
    x: tray.sidePad; y: tray.pad; height: list.rowH
    verticalAlignment: Text.AlignVCenter
    text: tray.bug.strings.t("noEvents")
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

    MouseArea { anchors.fill: parent; onClicked: tray.clicked() }

    // The latest one.
    Rectangle {
      anchors.fill: parent
      visible: row.index === 0
      radius: tray.bug.px(4)
      color: Qt.rgba(1, 1, 1, 0.11)
      border.color: "#FFFFFF"
      border.width: 1
    }

    Row {
      id: cells
      anchors.fill: parent
      anchors.leftMargin: tray.bug.px(6); anchors.rightMargin: tray.bug.px(6)
      spacing: tray.bug.px(8)

      Cell { units: 34; text: Format.period(row.modelData, tray.bug.strings) }
      Cell { units: 46; text: row.modelData.time.replace(/^0/, ""); horizontalAlignment: Text.AlignRight }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: tray.bug.px(42); height: tray.bug.px(19)
        radius: tray.bug.px(3)
        color: Teams.colors(row.modelData.team).primary
        border.color: Qt.lighter(color, 1.6)
        border.width: Teams.isDark(color) ? 1 : 0
        BugText {
          bug: tray.bug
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
        width: cells.width - x - cells.spacing - minutes.width
        text: row.modelData.what
        color: row.isGoal ? tray.bug.gold : "#D8D8D8"
        font.weight: row.isGoal ? Font.DemiBold : Font.Normal
      }
      Item {
        id: minutes
        anchors.verticalCenter: parent.verticalCenter
        width: tray.bug.px(58); height: tray.bug.px(19)
        Rectangle {
          visible: !row.isGoal
          anchors.right: parent.right
          width: Math.max(tray.bug.px(56), length.width + tray.bug.px(12)); height: parent.height
          radius: tray.bug.px(3)
          color: "transparent"
          border.color: tray.bug.amber
          border.width: Math.max(1, tray.bug.px(1.5))
          BugText {
            id: length
            bug: tray.bug
            anchors.centerIn: parent
            text: tray.bug.strings.t(row.modelData.major ? "major" : "minor").arg(row.modelData.mins)
            color: tray.bug.amber
            size: 16
          }
        }
      }
    }
  }

  // Elided when it runs long, where BugText would shrink.
  component Cell: BugText {
    property real units: 0
    bug: tray.bug
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    width: tray.bug.px(units)
    elide: Text.ElideRight
    color: "#9A9A9A"
    size: 20
    bold: false
  }
}
