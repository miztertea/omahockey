import QtQuick
import Quickshell
import qs.Commons

// What tests/render.sh draws: a grid of things, saved as one picture.
Rectangle {
  id: sheet

  required property string name
  default property alias cells: grid.data
  property alias columns: grid.columns
  property alias columnSpacing: grid.columnSpacing
  property alias rowSpacing: grid.rowSpacing
  property int margin: 20

  readonly property var args: Quickshell.env("ARGS").split(" ").filter(Boolean)
  readonly property var strings: Translations { directory: Qt.resolvedUrl("../../i18n") }
  function logoFor(abbrev) {
    return "file://" + Quickshell.env("HOME") + "/.cache/omarchy/miztertea.omahockey/logos/" + abbrev + ".svg"
  }
  // Everything is in place: time to start what moves.
  signal ready()

  width: grid.width + 2 * margin; height: grid.height + 2 * margin

  Grid { id: grid; x: sheet.margin; y: sheet.margin }

  Timer { interval: 1000; running: true; onTriggered: { sheet.ready(); shot.start() } }
  Timer {
    id: shot
    interval: 900
    onTriggered: sheet.grabToImage(picture => {
      if (picture.saveToFile(Quickshell.env("OUT"))) console.log("drawn: " + sheet.name)
      Qt.quit()
    })
  }
}
