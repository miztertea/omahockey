import QtQuick
import "../../lib"
import "../parts"

// A symbol to click, which says what it does under the mouse.
BugText {
  id: button

  property alias icon: button.text
  property string name: ""              // what it does, see "button." in i18n
  property bool above: false            // says so over it, not under it
  property real unit: 1                 // against its size on the panel
  readonly property color idle: mouse.containsMouse ? "#FFFFFF" : "#9A9A9A"
  readonly property alias hovered: mouse.containsMouse
  signal clicked()

  function px(n) { return bug.px(n * unit) }

  width: px(32); height: px(28)
  horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
  size: 25 * unit
  color: idle
  ClickArea { id: mouse; onClicked: button.clicked() }
  Rectangle {
    visible: mouse.containsMouse
    y: button.above ? -height - button.px(4) : parent.height
    anchors.right: parent.right
    width: hint.implicitWidth + button.px(16); height: button.px(26)
    radius: button.px(4)
    color: "#3A3A3A"
    BugText {
      id: hint
      bug: button.bug
      anchors.centerIn: parent
      text: button.bug.strings.t("button." + button.name)
      size: 18 * button.unit
      color: "#FFFFFF"
    }
  }
}
