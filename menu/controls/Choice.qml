import QtQuick

// A setting with a few answers.
Item {
  id: choice

  property string label: ""
  property alias value: buttons.value
  property alias options: buttons.options   // [{ value, label }, ...]
  signal picked(string value)

  width: parent.width
  height: buttons.implicitHeight

  Label { text: choice.label; anchors.verticalCenter: parent.verticalCenter }
  Buttons {
    id: buttons
    anchors.right: parent.right
    onChanged: value => choice.picked(value)
  }
}
