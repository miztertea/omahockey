import QtQuick
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// Where it all happened. The home team always shoots at the right end.
Column {
  id: page

  required property var bug
  property real room: Infinity
  readonly property var strings: bug.strings
  readonly property var marks: bug.game?.marks ?? []
  readonly property var periods: [...new Set(marks.map(mark => mark.period))]

  readonly property var kinds: ["goal", "shot", "miss", "hit"]
  property var hidden: ["hit"]
  property int only: 0                  // a period, or 0 for the whole game
  readonly property var shown: marks.filter(mark =>
    !hidden.includes(mark.kind) && (!only || mark.period === only))

  function toggle(kind) { hidden = hidden.includes(kind) ? hidden.filter(k => k !== kind) : hidden.concat(kind) }

  spacing: bug.px(8)

  // 200 feet by 85.
  Rectangle {
    id: ice
    readonly property real foot: Math.min(page.width / 200, (page.room - filters.height - page.spacing) / 85)
    readonly property color red: "#C8102E"
    readonly property color blue: "#1D4F9C"
    anchors.horizontalCenter: parent.horizontalCenter
    width: 200 * foot; height: 85 * foot
    radius: 28 * foot
    color: "#EEF3F7"
    clip: true

    component Line: Rectangle {
      property real at: 0
      property real feet: 1
      x: (100 + at) * ice.foot - width / 2
      width: Math.max(1, feet * ice.foot); height: ice.height
      opacity: 0.55
    }
    component Circle: Rectangle {
      property real atX: 0
      property real atY: 0
      width: 30 * ice.foot; height: width; radius: width / 2
      x: (100 + atX) * ice.foot - width / 2; y: (42.5 - atY) * ice.foot - height / 2
      color: "transparent"
      border.width: Math.max(1, 0.4 * ice.foot)
      opacity: 0.35
    }
    component Crest: Logo {
      anchors.verticalCenter: parent.verticalCenter
      height: 40 * ice.foot; width: height * 1.5
      opacity: 0.16
    }
    Crest { x: 46 * ice.foot - width / 2; source: page.bug.away.kit.logo }
    Crest { x: 154 * ice.foot - width / 2; source: page.bug.home.kit.logo }
    Line { color: ice.red }
    Line { at: -25; color: ice.blue }
    Line { at: 25; color: ice.blue }
    Line { at: -89; feet: 0.4; color: ice.red }
    Line { at: 89; feet: 0.4; color: ice.red }
    Circle { border.color: ice.blue }
    Repeater {
      model: [[-69, 22], [-69, -22], [69, 22], [69, -22]]
      delegate: Circle {
        required property var modelData
        atX: modelData[0]; atY: modelData[1]
        border.color: ice.red
      }
    }

    // Goals last, on top.
    Repeater {
      model: page.shown.filter(mark => mark.kind !== "goal").concat(page.shown.filter(mark => mark.kind === "goal"))
      delegate: Mark {
        required property var modelData
        bug: page.bug
        kind: modelData.kind
        team: page.bug[modelData.side].primary
        x: (100 + modelData.x) * ice.foot - width / 2; y: (42.5 - modelData.y) * ice.foot - height / 2
      }
    }
  }

  // What the marks are, to click on and off, and the periods.
  Item {
    id: filters
    width: parent.width; height: page.bug.px(30)
    Row {
      spacing: page.bug.px(16)
      Repeater {
        model: page.kinds
        delegate: Item {
          id: filter
          required property string modelData
          width: words.x + words.width; height: filters.height
          opacity: page.hidden.includes(modelData) ? 0.4 : 1
          Mark {
            id: sign
            bug: page.bug
            kind: filter.modelData
            team: "#8FA3B5"
            anchors.verticalCenter: parent.verticalCenter
          }
          BugText {
            id: words
            bug: page.bug
            x: page.bug.px(24); anchors.verticalCenter: parent.verticalCenter
            text: page.strings.t("mark." + filter.modelData)
            size: 19
            bold: false
            color: "#FFFFFF"
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: page.toggle(filter.modelData)
          }
        }
      }
    }
    Row {
      anchors.right: parent.right
      spacing: page.bug.px(4)
      visible: page.periods.length > 1
      Repeater {
        model: page.visible ? [0].concat(page.periods) : []
        delegate: Pill {
          required property int modelData
          bug: page.bug
          on: page.only === modelData
          text: modelData === 0 ? page.strings.t("panel.wholeGame")
            : Format.period({ period: modelData, periodType: "REG", maxRegulation: page.bug.game?.maxRegulation ?? 3 },
              page.strings)
          onClicked: page.only = modelData
        }
      }
    }
  }
}
