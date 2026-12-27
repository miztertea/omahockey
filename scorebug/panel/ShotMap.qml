import QtQuick
import "../../data/Teams.js" as Teams
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// Where it all happened.
Column {
  id: page

  required property var bug
  property real room: Infinity
  readonly property var strings: bug.strings
  readonly property var marks: bug.game?.marks ?? []
  readonly property var periods: [...new Set(marks.map(mark => mark.period))]

  readonly property var kinds: ["goal", "shot", "miss", "hit"]
  property var hidden: ["hit"]
  required property int only            // a period, or 0 for the whole game
  signal periodPicked(int period)
  readonly property var shown: marks.filter(mark =>
    !hidden.includes(mark.kind) && (!only || mark.period === only))

  function periodName(period) {
    return Format.period({ period, periodType: "REG", maxRegulation: bug.game?.maxRegulation ?? 3 }, strings)
  }
  function toggle(kind) { hidden = hidden.includes(kind) ? hidden.filter(k => k !== kind) : hidden.concat(kind) }

  spacing: bug.px(8)

  // Teams change ends every period. For the whole game each one's shots are all
  // at one end, the home team's on the right; a period by itself has the ends as
  // they were.
  readonly property int turn: only && marks.find(mark => mark.period === only)?.turned ? -1 : 1
  readonly property var onLeft: turn > 0 ? bug.away : bug.home
  readonly property var onRight: turn > 0 ? bug.home : bug.away
  readonly property color awayColor: Teams.apart([bug.away.primary, bug.away.accent, "#2B2B2B"], bug.home.primary)
  function colorOf(team) { return team.isHome ? team.primary : awayColor }

  Rink {
    id: rink
    readonly property real wide: 200 + 2 * boards
    readonly property real tall: 85 + 2 * boards
    anchors.horizontalCenter: parent.horizontalCenter
    foot: Math.min(page.width / wide, (page.room - filters.height - page.spacing) / tall)
    leftColor: page.colorOf(page.onLeft)
    rightColor: page.colorOf(page.onRight)

    component Crest: Logo {
      property real at: 0
      property real feet: 20
      anchors.verticalCenter: parent.verticalCenter
      x: rink.px(at) - width / 2
      height: feet * rink.foot; width: height * 1.5
    }
    // The home team's rink, and who shoots at which end.
    Crest { source: page.bug.home.kit.logo; opacity: 0.9 }
    Crest { at: -47; feet: 30; source: page.onLeft.kit.logo; opacity: 0.22 }
    Crest { at: 47; feet: 30; source: page.onRight.kit.logo; opacity: 0.22 }

    Repeater {
      model: page.shown
      delegate: Mark {
        required property var modelData
        bug: page.bug
        kind: modelData.kind
        team: page.colorOf(page.bug[modelData.side])
        number: modelData.number
        label: [modelData.who, page.periodName(modelData.period) + " " + modelData.time.replace(/^0/, "")]
          .filter(Boolean).join(" · ")
        x: rink.px(page.turn * modelData.x) - width / 2; y: rink.py(page.turn * modelData.y) - height / 2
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
            bug: page.bug
            kind: filter.modelData
            team: "#8FA3B5"
            anchors.verticalCenter: parent.verticalCenter
          }
          BugText {
            id: words
            bug: page.bug
            x: page.bug.px(filter.modelData === "goal" ? 30 : 18); anchors.verticalCenter: parent.verticalCenter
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
            : page.periodName(modelData)
          onClicked: page.periodPicked(modelData)
        }
      }
    }
  }
}
