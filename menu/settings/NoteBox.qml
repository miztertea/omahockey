import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/Bricks.js" as Bricks
import "../../lib/Settings.js" as Settings
import "../controls"

// What every notification is made of, laid out as one: the picture, and two
// lines beside it to drag the parts between.
Item {
  id: box

  required property var page            // a SettingsPage, or see HookBox.qml
  property bool pictured: true          // or only the lines
  readonly property var strings: page.strings
  readonly property var config: page.config
  readonly property var unused: Settings.NOTE_PARTS.filter(part =>
    !config.noteTop.includes(part) && !config.noteBottom.includes(part))
  readonly property real linesAt: Style.space(200)

  // The one that's under way, and the line and the gap it would go in, if any.
  property string held: ""
  onConfigChanged: held = ""            // from somewhere else
  property string line: ""
  property int gap: -1
  property point at
  function carry(part, x, y) {
    held = part; at = Qt.point(x, y)
    const over = [first, second].find(tray => tray.gapAt(box, x, y) >= 0)
    line = over?.key ?? ""
    gap = over ? over.gapAt(box, x, y) : -1
  }
  function letGo() { const part = held; held = ""; place(part, line, gap) }
  function place(part, line, gap) { page.changed(Settings.placeNote(config, part, line, gap)) }

  width: parent.width; height: rows.height
  z: held ? 1 : 0

  component Part: DragTile {
    id: part
    required property string modelData
    implicitWidth: name.implicitWidth + Style.space(24)
    opacity: box.held === modelData ? 0.3 : 1
    onCarry: (x, y) => { const to = part.mapToItem(box, x, y); box.carry(modelData, to.x, to.y) }
    onDropped: box.letGo()
    onCanceled: box.held = ""
    Label { id: name; anchors.centerIn: parent; text: box.strings.t("note." + part.modelData) }
  }
  component Line: DropLine {
    id: tray
    required property string key
    width: parent.width
    line: box.config[key]
    gap: box.held && box.line === key ? box.gap : -1
    empty: box.strings.t("bricks.empty")
    delegate: Part {
      id: used
      on: true
      required property int index
      onTapped: { if (activeFocus) tray.kept = index; box.place(modelData, "", -1) }
      onNudged: way => tray.nudge(index, way, gap => box.place(modelData, tray.key, gap))
      Label {
        visible: used.hovered && !box.held
        anchors { right: parent.right; top: parent.top; rightMargin: Style.space(3) }
        text: "×"
        muted: true
      }
    }
    Label {
      x: -box.linesAt + (box.pictured ? picture.width + Style.space(16) : 0)
      anchors.verticalCenter: parent.verticalCenter
      text: box.strings.t("option." + tray.key)
    }
  }

  Column {
    id: rows
    width: parent.width
    spacing: Style.space(12)

    Item {
      width: parent.width; height: lines.height
      Rectangle {
        id: picture
        visible: box.pictured
        readonly property string icon: Bricks.ICONS[box.config.noteIcon] ?? ""
        width: Style.space(104); height: parent.height
        radius: Style.cornerRadius
        color: Util.alpha(Commons.Color.popups.text, 0.04)
        border { width: 1; color: Util.alpha(Commons.Color.popups.text, 0.2) }
        Logo {
          visible: Settings.NOTE_LOGOS.indexOf(box.config.noteIcon) > 0
          anchors { fill: parent; margins: Style.space(8) }
          source: box.pictured ? box.page.feed.kit(box.config.teams[0] ?? "CAR").logo : ""
        }
        Label { anchors.centerIn: parent; text: picture.icon; font.pixelSize: Style.space(46) }
      }
      Column {
        id: lines
        x: box.linesAt
        width: parent.width - x
        spacing: Style.space(6)
        Line { id: first; key: "noteTop" }
        Line { id: second; key: "noteBottom" }
      }
    }

    Item {
      width: parent.width; height: spare.height
      Label { text: box.strings.t("notifications.unused"); anchors.verticalCenter: parent.verticalCenter }
      DropLine {
        id: spare
        x: box.linesAt
        width: parent.width - x
        line: box.unused
        delegate: Part { onTapped: box.place(modelData, "noteBottom", box.config.noteBottom.length) }
      }
    }

    Item {
      visible: box.pictured
      width: parent.width; height: icons.height
      Label { text: box.strings.t("notifications.icon"); anchors.verticalCenter: parent.verticalCenter }
      Column {
        id: icons
        x: box.linesAt
        width: parent.width - x
        spacing: Style.space(6)
        Segments {
          width: parent.width
          stretch: true
          options: Settings.NOTE_LOGOS.map(value => ({ value, label: box.strings.t("noteIcon." + value) }))
          value: box.config.noteIcon ?? ""
          onPicked: noteIcon => box.page.changed({ noteIcon })
        }
        Row {
          id: marks
          readonly property var names: Object.keys(Bricks.ICONS)
          width: parent.width
          spacing: Style.space(6)
          Repeater {
            model: marks.names
            delegate: Tile {
              required property string modelData
              width: (marks.width + marks.spacing) / marks.names.length - marks.spacing; height: Style.space(32)
              on: box.config.noteIcon === modelData
              onClicked: box.page.changed({ noteIcon: modelData })
              Label { anchors.centerIn: parent; text: Bricks.ICONS[parent.modelData]; font.pixelSize: Style.space(17) }
            }
          }
        }
      }
    }
  }

  // Over everything else.
  Part {
    visible: box.held !== ""
    modelData: box.held
    on: true
    opacity: box.gap >= 0 ? 1 : 0.5
    x: box.at.x - width / 2; y: box.at.y - height / 2
  }
}
