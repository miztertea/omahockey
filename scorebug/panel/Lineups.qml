import QtQuick

// How a team is expected to line up, line by line.
Column {
  id: page

  required property var bug
  required property string side
  required property var team            // see Lineups.js
  readonly property var strings: bug.strings

  function cards(players) {
    return players.map(({ player, first, who, number, photo }) => ({
      player, photo, team: bug[side].abbrev, over: number && "#" + number, who, under: first
    }))
  }

  spacing: bug.px(8)

  Repeater {
    model: ["forwards", "defense", "goalies"]
    delegate: Section {
      id: group
      required property string modelData
      readonly property var lines: modelData === "goalies" ? [page.team.goalies] : page.team[modelData]
      bug: page.bug
      title: page.strings.t("lineups." + group.modelData)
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
      text: page.team[modelData] ?? ""
      lines: 4
    }
  }
}
