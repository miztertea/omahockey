import QtQuick

// The pages within a tab: words on a line, with a mark under the open one.
Item {
  property alias options: words.options
  property alias value: words.value
  signal picked(string value)

  width: parent.width
  height: words.height

  Divider { anchors.bottom: parent.bottom }
  Segments { id: words; line: true; onPicked: value => parent.picked(value) }
}
