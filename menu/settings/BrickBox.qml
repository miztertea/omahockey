import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../data/Teams.js" as Teams
import "../../lib/BarLine.js" as BarLine
import "../../lib/Bricks.js" as Bricks
import "../controls"

// One of the bar's lines to build: the bricks it has, and all there are. Drag
// them in, around and out, or click to add one or take it out.
Column {
  id: box

  required property SettingsPage page
  required property string which        // of the lines, see Bricks.js
  required property var game            // and about, for what they say: see BarLine.js
  required property var about
  readonly property var strings: page.strings
  readonly property var line: page.config[which]
  function save(line) { page.changed({ [which]: line }) }

  // The one that's under way: where it was in the line, or -1, and the gap it
  // would go in, or -1 for none.
  property string held: ""
  onLineChanged: held = ""              // from somewhere else
  property int from: -1
  property int gap: -1
  property point at
  function carry(key, index, x, y) {
    held = key; from = index; at = Qt.point(x, y)
    gap = tray.gapAt(box, x, y)
  }
  function letGo() {
    const wasHeld = held
    held = ""
    if (gap >= 0 || from >= 0) save(Bricks.put(line, wasHeld, from, gap))
  }

  width: parent.width
  spacing: Style.space(10)
  z: held ? 1 : 0

  // Something with a brick on it that can be carried off.
  component Block: DragTile {
    id: block
    required property string brick
    property int spot: -1               // in the line
    property var piece: BarLine.piece([brick], 0, box.game, box.about)

    implicitWidth: face.implicitWidth + Style.space(18)
    opacity: box.held && box.held === brick && box.from === spot ? 0.3 : 1
    onCarry: (x, y) => { const to = block.mapToItem(box, x, y); box.carry(brick, spot, to.x, to.y) }
    onDropped: box.letGo()
    onCanceled: box.held = ""
    Brick {
      id: face
      anchors.centerIn: parent
      scale: Math.min(1, (block.width - Style.space(8)) / implicitWidth)
      feed: box.page.feed
      // There's not much to see of a space, or of what isn't known now.
      piece: block.brick === "space" ? { text: "␣" } : isEmpty(block.piece) ? { text: "…" } : block.piece
      function isEmpty({ icon, logo, text }) { return !icon && !logo && !text }
    }
  }

  // One there is. Marks can be used over and over.
  component Supply: Block {
    readonly property bool isMark: brick in Bricks.MARKS
    on: !isMark && box.line.includes(brick)
    onTapped: box.save(on ? box.line.filter(key => key !== brick) : Bricks.put(box.line, brick, -1, box.line.length))
  }
  component Name: Label { muted: true }

  // ---- The line ------------------------------------------------------------

  DropLine {
    id: tray
    z: 1
    width: parent.width
    line: box.line
    gap: box.held ? box.gap : -1
    empty: box.strings.t("bricks.empty")
    delegate: Block {
      id: chip
      required property string modelData
      required property int index
      brick: modelData; spot: index
      piece: BarLine.piece(box.line, index, box.game, box.about)
      on: true
      onTapped: { if (activeFocus) tray.kept = index; box.save(Bricks.put(box.line, brick, index, -1)) }
      onNudged: way => tray.nudge(index, way, gap => box.save(Bricks.put(box.line, brick, index, gap)))
      Name {
        visible: chip.hovered && !box.held
        anchors { right: parent.right; top: parent.top; rightMargin: Style.space(3) }
        text: "×"
      }
    }
    // The one that's under way, over everything else.
    Block {
      visible: box.held !== ""
      brick: box.held; spot: -2
      on: true
      opacity: box.gap >= 0 ? 1 : 0.5
      x: box.at.x - tray.x - width / 2; y: box.at.y - tray.y - height / 2
    }
  }

  // ---- All there are -------------------------------------------------------

  Segments {
    id: drawers
    width: parent.width
    stretch: true
    options: ["teams", "season", "game", "extras", "ready"].map(value =>
      ({ value, label: box.strings.t("drawer." + value) }))
    value: "teams"
    onPicked: name => value = name
  }
  readonly property real first: Style.space(132)

  // A row for each part, with one for every side.
  component Sides: Grid {
    id: sides
    required property var parts
    readonly property real cell: (width - box.first - 4 * spacing) / 4
    width: parent.width
    columns: 5
    spacing: Style.space(6)

    Item { width: box.first; height: 1 }
    Repeater {
      model: Bricks.SIDES
      delegate: Name {
        required property string modelData
        width: sides.cell
        horizontalAlignment: Text.AlignHCenter
        text: box.strings.t("bricks." + modelData)
      }
    }
    Repeater {
      model: [].concat(...sides.parts.map(part => ["", ...Bricks.SIDES].map(side => ({ side, part }))))
      delegate: Loader {
        id: cell
        required property var modelData
        width: modelData.side ? sides.cell : box.first; height: Style.space(32)
        sourceComponent: modelData.side ? supply : name
        Component { id: supply; Supply { brick: cell.modelData.side + "." + cell.modelData.part } }
        Component {
          id: name
          Name { verticalAlignment: Text.AlignVCenter; text: box.strings.t("bricks." + cell.modelData.part) }
        }
      }
    }
  }
  component Shelf: Row {
    id: shelf
    required property string name
    required property var bricks
    default property alias more: things.data
    width: parent.width
    spacing: Style.space(6)
    Name {
      width: box.first; height: Style.space(32)
      verticalAlignment: Text.AlignVCenter
      text: box.strings.t("bricks." + shelf.name)
    }
    Flow {
      id: things
      width: parent.width - box.first - shelf.spacing
      spacing: shelf.spacing
      Repeater { model: shelf.bricks; delegate: Supply { required property string modelData; brick: modelData } }
    }
  }
  Sides { visible: drawers.value === "teams"; parts: Bricks.PARTS[box.which] }
  Sides { visible: drawers.value === "season"; parts: Bricks.SEASON }

  // Each with its name, two abreast.
  Grid {
    id: words
    visible: drawers.value === "game"
    width: parent.width
    columns: 2; spacing: Style.space(6)
    Repeater {
      model: Bricks.WORDS[box.which]
      delegate: Shelf {
        required property string modelData
        width: (words.width - words.spacing) / 2
        name: modelData; bricks: [modelData]
      }
    }
  }

  Shelf { visible: drawers.value === "extras"; name: "marks"; bricks: Object.keys(Bricks.MARKS) }
  Shelf { visible: drawers.value === "extras"; name: "icons"; bricks: Object.keys(Bricks.ICONS) }
  Shelf {
    visible: drawers.value === "extras"
    name: "text"
    bricks: []
    TextField {
      width: Style.space(220)
      maximumLength: Bricks.MOST_LETTERS
      foreground: Commons.Color.popups.text
      placeholderText: box.strings.t("bricks.yours")
      onAccepted: {
        const key = "text." + text.trim()
        if (Bricks.isBrick(key, box.which)) box.save(Bricks.put(box.line, key, -1, box.line.length))
        if (box.line.includes(key)) clear()
      }
    }
  }
  Shelf {
    id: any
    visible: drawers.value === "extras"
    property bool open: false
    readonly property var picked: box.line.filter(key => key.startsWith("logo.")).map(key => key.slice(5))
    name: "any"
    bricks: []
    Tile {
      width: caption.implicitWidth + Style.space(22); height: Style.space(32)
      on: any.open || any.picked.length > 0
      onClicked: any.open = !any.open
      Label {
        id: caption
        anchors.centerIn: parent
        text: box.strings.t("bar.allTeams") + "  " + (any.open ? "\u{F0143}" : "\u{F0140}")
      }
    }
  }
  TeamGrid {
    visible: any.visible && any.open
    page: box.page
    picked: any.picked
    onClicked: abbrev => {
      const key = "logo." + abbrev
      box.save(box.line.includes(key) ? box.line.filter(other => other !== key)
        : Bricks.put(box.line, key, -1, box.line.length))
    }
  }

  Repeater {
    model: Bricks.READY[box.which]
    delegate: Tile {
      id: ready
      required property var modelData
      visible: drawers.value === "ready"
      width: box.width; height: Style.space(34)
      on: box.line.join() === modelData.join()
      onClicked: box.save(modelData)
      BrickLine {
        anchors.centerIn: parent
        pieces: BarLine.pieces(ready.modelData, box.game, box.about); feed: box.page.feed
      }
    }
  }
}
