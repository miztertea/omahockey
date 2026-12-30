import QtQuick
import QtQuick.Controls
import "../../data/Details.js" as Details
import "../../data/Linescore.js" as Linescore
import "../../data/Shots.js" as ShotData
import "../../data/Teams.js" as Teams
import "../../lib"
import "../../lib/Format.js" as Format
import "../parts"

// Where it all happened, with every shot in a list underneath.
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
  signal opened(var what)
  readonly property var played: marks.filter(mark => !only || mark.period === only)
  readonly property var shown: played.filter(mark => !hidden.includes(mark.kind))

  // The list, newest first, and which of them the mouse is on.
  readonly property var shots: shown.filter(({ kind }) => kind !== "hit").reverse()
  readonly property var goals: bug.game ? Linescore.goals(bug.game) : []
  property string pointed: ""
  function keyOf({ kind, side, period, time, who }) { return [kind, side, period, time, who].join(" ") }
  function goalOf({ kind, side, period, time }) {
    return kind !== "goal" ? null : goals.find(goal =>
      goal.period === period && goal.time === time && goal.team === bug[side].abbrev) ?? null
  }
  function whenOf({ period, time }) { return periodName(period) + " " + time.replace(/^0/, "") }
  function distance(feet) {
    return strings.t(bug.miles ? "unit.feet" : "unit.meters").arg(Math.round(bug.miles ? feet : feet * 0.3048))
  }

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
    // Where there's no room for much of one, the page scrolls.
    foot: Math.min(page.width / wide, Math.max(page.width / wide / 2,
      (page.room - filters.height - list.least - 2 * page.spacing) / tall))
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
        readonly property var goal: page.goalOf(modelData)
        lit: page.pointed === page.keyOf(modelData)
        label: [modelData.who].concat(kind === "hit" ? [] : [Format.shot(modelData, goal, page.strings),
          page.distance(modelData.feet)], page.whenOf(modelData)).filter(Boolean).join(" · ")
        x: rink.px(page.turn * modelData.x) - width / 2; y: rink.py(page.turn * modelData.y) - height / 2
        ClickArea { enabled: parent.goal !== null; hoverEnabled: false; onClicked: page.opened({ goal: parent.goal }) }
      }
    }
  }

  // What the marks are, to click on and off, and the periods.
  Item {
    id: filters
    width: parent.width; height: page.bug.px(34)
    Row {
      spacing: page.bug.px(8)
      Repeater {
        model: page.kinds
        delegate: Item {
          id: filter
          required property string modelData
          width: words.x + words.width + page.bug.px(8); height: filters.height
          opacity: page.hidden.includes(modelData) ? 0.4 : 1
          Rectangle {
            anchors { fill: parent; topMargin: page.bug.px(2); bottomMargin: page.bug.px(2) }
            radius: page.bug.px(3)
            color: Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.22 : 0.08)
          }
          Mark {
            bug: page.bug
            kind: filter.modelData
            team: "#8FA3B5"
            x: page.bug.px(6)
            anchors.verticalCenter: parent.verticalCenter
          }
          BugText {
            id: words
            bug: page.bug
            x: page.bug.px(filter.modelData === "goal" ? 36 : 24); anchors.verticalCenter: parent.verticalCenter
            text: page.strings.t("mark." + filter.modelData)
            size: 19
            bold: false
            color: "#FFFFFF"
          }
          ClickArea { id: mouse; onClicked: page.toggle(filter.modelData) }
        }
      }
    }
    Segments {
      anchors.right: parent.right
      visible: page.periods.length > 1
      bug: page.bug
      options: [0].concat(page.periods).map(value =>
        ({ value, label: value ? page.periodName(value) : page.strings.t("panel.game") }))
      value: page.only
      onPicked: period => page.periodPicked(period)
    }
  }

  ListView {
    id: list
    // The rink makes room for this much of it.
    readonly property real least: page.bug.px(210)
    readonly property real rowW: width - page.bug.px(8)     // clear of the scroll mark

    width: page.width
    height: Math.min(contentHeight, Math.floor(page.room - rink.height - filters.height - 2 * page.spacing))
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    spacing: page.bug.px(4)
    ScrollBar.vertical: ScrollMark { thickness: page.bug.px(4); color: "#6A6A6A" }

    header: Item {
      width: list.rowW; height: both.height + page.bug.px(8)
      Section {
        id: both
        readonly property var away: ShotData.shooting(page.played, "away")
        readonly property var home: ShotData.shooting(page.played, "home")
        bug: page.bug
        title: page.strings.t("shots.all")
        component Line: Versus {
          required property string key
          readonly property var values: [both.away[key], both.home[key]]
          function words(value) { return key !== "feet" ? String(value) : value < 0 ? "" : page.distance(value) }
          bug: page.bug
          label: page.strings.t("shots." + (key === "feet" ? "distance" : key))
          away: words(values[0]); home: words(values[1])
          compared: key !== "feet"; part: Details.part(...values)
        }
        Line { key: "tries" }
        Line { key: "onNet" }
        Line { key: "close" }
        Line { key: "feet" }
      }
    }
    // By number, so that a new one doesn't take the list back to the top.
    model: page.shots.length
    readonly property var nobody: ({ kind: "shot", side: "home", period: 1, time: "", player: "", who: "", feet: 0 })
    delegate: ShotRow {
      required property int index
      readonly property string key: page.keyOf(shot)
      width: list.rowW
      bug: page.bug
      shot: page.shots[index] ?? list.nobody
      goal: page.goalOf(shot)
      hasClip: !!goal && !!page.bug.details?.clips[Details.goalKey(goal)]
      when: page.whenOf(shot); distance: page.distance(shot.feet)
      onPointedAtChanged: page.pointed = pointedAt ? key : page.pointed === key ? "" : page.pointed
      onOpened: page.opened({ goal })
    }
  }
}
