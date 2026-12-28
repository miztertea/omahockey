import QtQuick
import Quickshell
import qs.Commons
import "../../data/Throwbacks.js" as Throwbacks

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
  readonly property string era: Throwbacks.ERAS.find(name => args.includes("--" + name)) ?? "today"
  readonly property var strings: Translations { directory: Qt.resolvedUrl("../../i18n") }
  // OFFLINE=1 is for where nobody looks at the picture, only at whether it can be
  // drawn: nothing is asked of the league, so there are no logos or photos.
  readonly property bool offline: Quickshell.env("OFFLINE") === "1"
  readonly property string protocols: offline ? "=file" : "=https"
  // Today's logos from the plugin's cache, and older ones from the league.
  function kitFor(abbrev, era = sheet.era) {
    const { file, primary, accent } = Throwbacks.kit(abbrev, era)
    const logo = !file || offline ? "" : file === abbrev
      ? "file://" + Quickshell.env("HOME") + "/.cache/omarchy/miztertea.omahockey/logos/" + file + ".svg"
      : "https://assets.nhle.com/logos/nhl/svg/" + file + "_dark.svg"
    return { logo, primary, accent }
  }
  // What isn't a page of the menu goes over the default theme's wallpaper.
  property bool wallpaper: false
  readonly property string art: (Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy")
    + "/themes/tokyo-night/backgrounds/0-liftoff.webp"
  // Everything is in place: time to start what moves.
  signal ready()

  width: grid.width + 2 * margin; height: grid.height + 2 * margin

  Image {
    visible: sheet.wallpaper
    anchors.fill: parent
    source: sheet.wallpaper ? "file://" + sheet.art : ""
    fillMode: Image.PreserveAspectCrop
  }
  Grid { id: grid; x: sheet.margin; y: sheet.margin }

  Timer { interval: 2500; running: true; onTriggered: { sheet.ready(); shot.start() } }
  Timer {
    id: shot
    interval: 900
    onTriggered: sheet.grabToImage(picture => {
      if (picture.saveToFile(Quickshell.env("OUT"))) console.log("drawn: " + sheet.name)
      Qt.quit()
    })
  }
}
