import QtQuick
import "../parts"

// A team's retired numbers, on banners like the ones over its ice.
Flow {
  id: rafters

  required property var bug
  required property TeamSide team
  required property var numbers         // [{ number, who, years }]
  readonly property int perRow: 6

  width: parent?.width ?? 0
  spacing: bug.px(8)
  Repeater {
    model: rafters.numbers
    delegate: Canvas {
      id: banner
      required property var modelData
      readonly property color primary: rafters.team.primary
      readonly property color accent: rafters.team.accent === primary ? "#FFFFFF" : rafters.team.accent
      width: Math.floor((rafters.width - (rafters.perRow - 1) * rafters.spacing) / rafters.perRow)
      height: rafters.bug.px(104)
      onPrimaryChanged: requestPaint()
      onAccentChanged: requestPaint()
      // Cloth with a point at the bottom, and a border sewn on.
      onPaint: {
        const c = getContext("2d"), edge = rafters.bug.px(3), point = rafters.bug.px(12)
        const cloth = (inset, fill) => {
          c.beginPath()
          c.moveTo(inset, 0); c.lineTo(width - inset, 0)
          c.lineTo(width - inset, height - point - inset); c.lineTo(width / 2, height - inset * 1.4)
          c.lineTo(inset, height - point - inset)
          c.closePath(); c.fillStyle = fill; c.fill()
        }
        const light = c.createLinearGradient(0, 0, 0, height)
        light.addColorStop(0, Qt.lighter(primary, 1.15)); light.addColorStop(1, Qt.darker(primary, 1.4))
        c.reset()
        cloth(0, accent)
        cloth(edge, light)
      }
      Column {
        width: parent.width - rafters.bug.px(14)
        anchors.horizontalCenter: parent.horizontalCenter
        y: rafters.bug.px(6)
        BugText {
          bug: rafters.bug
          anchors.horizontalCenter: parent.horizontalCenter
          text: banner.modelData.number
          size: 42
          color: rafters.team.textColor
        }
        BugText {
          bug: rafters.bug
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.WordWrap
          maximumLineCount: 2
          elide: Text.ElideRight
          text: banner.modelData.who
          size: 16
          color: rafters.team.textColor
        }
      }
    }
  }
}
