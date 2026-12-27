import QtQuick
import "../../data/Teams.js" as Teams
import "../../data/Throwbacks.js" as Throwbacks
import "../../lib"

// Every team in every era, two teams to a row, on its colors: today first, then
// back through the decades.
Sheet {
  id: sheet

  name: "Throwbacks"
  color: "#5A6B78"
  columns: 10; columnSpacing: 8; rowSpacing: 8

  Repeater {
    model: Teams.TEAMS
    delegate: Repeater {
      id: team
      required property var modelData
      model: Throwbacks.ERAS
      delegate: Rectangle {
        required property string modelData
        readonly property var kit: sheet.kitFor(team.modelData.abbrev, modelData)
        width: 160; height: 70
        color: kit.primary
        Logo { width: 105; height: 70; source: parent.kit.logo }
        Text {
          x: 100; anchors.verticalCenter: parent.verticalCenter
          text: team.modelData.abbrev
          color: Teams.textOn(parent.color)
          font { pixelSize: 20; bold: true }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 6; color: parent.kit.accent }
      }
    }
  }
}
