import QtQuick

// A note for each side, on plates of the same width. Gone when both are empty.
Row {
  id: pair

  required property var bug
  property string label: ""             // in gold, ahead of both
  property string away: ""
  property string home: ""

  spacing: bug.px(8)
  visible: away !== "" || home !== ""

  component Half: Plate { bug: pair.bug; width: (pair.width - pair.spacing) / 2; label: pair.label }
  Half { text: pair.away }
  Half { text: pair.home; mirrored: true }
}
