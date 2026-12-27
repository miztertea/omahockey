import QtQuick

// Makes all of what it's in something to click.
MouseArea {
  anchors.fill: parent
  hoverEnabled: true
  cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
}
