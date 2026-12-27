import QtQuick
import "../parts"

// How a team is expected to line up, line by line.
Column {
  id: page

  required property var bug
  required property string side
  signal picked(string side)

  readonly property var strings: bug.strings
  readonly property var preview: bug.almanac?.preview
  readonly property var team: preview?.lineups?.[side]

  function cards(players) {
    return players.map(({ player, first, who, number, photo }) => ({
      player, photo, team: bug[side].abbrev, over: number && "#" + number, who, under: first
    }))
  }

  spacing: bug.px(8)

  TeamPick { bug: page.bug; side: page.side; onPicked: side => page.picked(side) }
  Repeater {
    model: page.team ? ["forwards", "defense", "goalies"] : []
    delegate: Column {
      id: group
      required property string modelData
      readonly property var lines: modelData === "goalies" ? [page.team.goalies] : page.team[modelData]
      width: page.width
      spacing: page.bug.px(6)
      Heading { bug: page.bug; text: page.strings.t("lineups." + group.modelData) }
      Repeater {
        model: group.lines
        delegate: Cards {
          required property var modelData
          bug: page.bug
          small: true
          columns: group.modelData === "forwards" ? 3 : 2
          players: page.cards(modelData)
        }
      }
    }
  }
  Repeater {
    model: ["scratched", "injured"]
    delegate: Plate {
      required property string modelData
      bug: page.bug
      width: page.width
      visible: text !== ""
      label: page.strings.t("lineups." + modelData)
      text: page.team?.[modelData] ?? ""
      lines: 4
    }
  }
  BugText {
    bug: page.bug
    visible: !page.team
    text: page.strings.t(page.preview ? "lineups.none" : "panel.loading")
    size: 20
    bold: false
    color: "#9A9A9A"
  }
}
