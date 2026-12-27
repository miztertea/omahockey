import QtQuick
import "../../lib"
import "../parts"

// The panel's pages, with a gold line under the open one.
Item {
  id: tabs

  required property var bug
  required property var names
  required property string value
  signal picked(string name)
  readonly property Item current: labels.children[names.indexOf(value)] ?? null

  width: parent.width; height: bug.px(30)

  Row {
    id: labels
    Repeater {
      model: tabs.names
      delegate: Item {
        id: tab
        required property string modelData
        width: name.implicitWidth + tabs.bug.px(24); height: tabs.height
        BugText {
          id: name
          bug: tabs.bug
          anchors.centerIn: parent
          text: tabs.bug.strings.t("panel." + tab.modelData)
          size: 21
          color: tab.modelData === tabs.value || mouse.containsMouse ? "#FFFFFF" : "#9A9A9A"
        }
        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: tabs.picked(tab.modelData)
        }
      }
    }
  }
  Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.12) }
  Rectangle {
    anchors.bottom: parent.bottom
    x: tabs.current?.x ?? 0; width: tabs.current?.width ?? 0; height: Math.max(2, tabs.bug.px(2))
    color: tabs.bug.gold
    Behavior on x { EaseOut { ms: 180 } }
    Behavior on width { EaseOut { ms: 180 } }
  }
}
