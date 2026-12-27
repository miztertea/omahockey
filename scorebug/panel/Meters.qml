import QtQuick

// The league's measurements, two to a row.
Grid {
  id: meters

  required property var bug
  required property var stats
  required property var noteFor         // the words for one, and how much of the bar
  required property var partFor

  width: parent?.width ?? 0
  columns: 2
  spacing: bug.px(8)
  Repeater {
    model: meters.stats
    delegate: Meter {
      required property var modelData
      bug: meters.bug
      width: (meters.width - meters.spacing) / 2
      stat: modelData; note: meters.noteFor(modelData); part: meters.partFor(modelData)
    }
  }
}
