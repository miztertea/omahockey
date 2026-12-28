import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"

// Down the side, a button for each page.
Column {
  id: buttons

  required property var pages           // [{ value, label, icon }, ...]
  required property string value
  signal picked(string value)

  readonly property int index: pages.findIndex(page => page.value === value)
  function step(by) {
    const next = pages[index + by]
    if (next) picked(next.value)
    return !!next
  }

  spacing: Style.space(6)
  activeFocusOnTab: true
  Keys.onUpPressed: event => { event.accepted = step(-1) }
  Keys.onDownPressed: event => { event.accepted = step(1) }

  Repeater {
    model: buttons.pages
    delegate: Card {
      id: button
      required property var modelData
      readonly property bool on: modelData.value === buttons.value
      width: buttons.width; height: Style.space(40)
      color: on ? Util.alpha(Commons.Color.accent, 0.28)
        : Util.alpha(Commons.Color.popups.text, mouse.containsMouse ? 0.13 : 0.045)
      border.color: on ? Commons.Color.accent : Util.alpha(Commons.Color.popups.text, 0.1)
      scale: mouse.pressed ? 0.97 : 1
      Behavior on color { ColorAnimation { duration: Style.duration(120) } }
      Behavior on scale { EaseOut { ms: 100 } }

      Rectangle {
        width: Style.space(4); height: button.on ? parent.height : 0
        anchors.verticalCenter: parent.verticalCenter
        color: Commons.Color.accent
        Behavior on height { EaseOut { ms: 180 } }
      }
      Label {
        id: icon
        anchors { left: parent.left; leftMargin: Style.space(14); verticalCenter: parent.verticalCenter }
        width: Style.space(22)
        horizontalAlignment: Text.AlignHCenter
        text: button.modelData.icon
        font.pixelSize: Style.font.iconLarge
        muted: !button.on
      }
      Label {
        anchors { left: icon.right; leftMargin: Style.space(10); right: parent.right; rightMargin: Style.space(6) }
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: button.modelData.label
        font.bold: button.on
        muted: !button.on && !mouse.containsMouse
      }
      FocusRing { visible: button.on && buttons.activeFocus }
      ClickArea { id: mouse; onClicked: { buttons.forceActiveFocus(); buttons.picked(button.modelData.value) } }
    }
  }
}
