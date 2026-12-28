import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../data/Teams.js" as Teams
import "../../lib"
import "../../lib/BarLine.js" as BarLine
import "../../lib/Demo.js" as Demo
import "../../lib/Format.js" as Format
import "../../lib/Settings.js" as Settings
import "../controls"

// What the bar shows, piece by piece, and where along it. The line on top is
// how it will look.
SettingsPage {
  id: root
  name: "bar"

  property bool vertical: false         // the bar is down a side of the screen
  property string section: ""           // the part of the bar it's in
  signal moved(string section)

  property bool live: feed.current !== null
  readonly property string locale: Commons.I18n.formatLocale

  // The next game and one that's on, as told from the top team's side.
  readonly property var look: Object.assign({}, config, { teams: config.teams.slice(0, 1) })
  readonly property var liveGame: Demo.sample(look.teams)
  readonly property var nextGame: feed.nextGames.find(game => [game.away, game.home].includes(look.teams[0]))
    ?? { away: liveGame.away.abbrev, home: liveGame.home.abbrev, start: feed.now + 5 * 3600000, tbd: false }
  readonly property var parts: live ? BarLine.live(liveGame, look, 2, strings)
    : BarLine.next(nextGame, look, feed.now, strings, locale)
  // An answer by what it would say.
  function whoFor(game, style) { return BarLine.who(game, style, false, look, strings) || strings.t("off") }

  Section {
    title: root.strings.t("bar.look")
    Segments {
      visible: !root.vertical
      width: parent.width
      stretch: true
      options: ["next", "live"].map(value => ({ value, label: root.strings.t("barState." + value) }))
      value: root.live ? "live" : "next"
      onPicked: value => root.live = value === "live"
    }
    Preview { visible: !root.vertical; width: parent.width }
    About { visible: root.vertical; text: root.strings.t("bar.vertical") }
    Row {
      id: icons
      width: parent.width
      spacing: Style.space(6)
      Repeater {
        model: Object.keys(Settings.BAR_ICONS)
        delegate: Tile {
          id: tile
          required property string modelData
          width: (icons.width - 6 * icons.spacing) / 7; height: Style.space(40)
          on: root.config.barIcon === modelData
          onClicked: root.changed({ barIcon: modelData })
          Icon { anchors.centerIn: parent; name: tile.modelData; size: Style.space(22) }
          Label { visible: tile.modelData === "none"; anchors.centerIn: parent; text: root.strings.t("bar.noIcon") }
        }
      }
    }
    LogoPick { visible: root.config.barIcon === "logo" }
    Choice {
      visible: !root.vertical && !root.live
      page: root; key: "barNextTeams"; values: Settings.BAR_TEAMS
      nameOf: style => root.whoFor(BarLine.sides(root.nextGame), style)
    }
    Choice {
      visible: !root.vertical && !root.live
      page: root; key: "barNextWhen"; values: Settings.BAR_WHEN
      nameOf: style => BarLine.when(root.nextGame, style, root.feed.now, root.strings, root.locale)
        || root.strings.t("off")
    }
    Choice {
      visible: !root.vertical && root.live
      page: root; key: "barLiveTeams"; values: Settings.BAR_TEAMS
      nameOf: style => root.whoFor(root.liveGame, style)
    }
    Chips {
      visible: !root.vertical && root.live
      page: root; icons: ({ barScore: "\u{F03A0}", barClock: "\u{F0150}", barMore: "\u{F0279}" })
    }
    Choice { page: root; key: "barFinal"; values: Settings.BAR_FINAL }
  }

  Section {
    title: root.strings.t("bar.place")
    Places { id: spots; width: parent.width }
  }

  readonly property string logoTeam: BarLine.logoTeam(look, null, false) || "CAR"

  // Whose logo: whichever of yours is playing, one of yours, or anybody's.
  component LogoPick: Column {
    id: pick
    property bool all: false
    readonly property var teams: root.config.teams
    // As many as fit beside the rest; the others are under all of them.
    readonly property var ours: teams.length > 4 ? [] : teams
    readonly property string chosen: root.config.barLogo
    function choose(barLogo) { root.changed({ barLogo }) }

    width: parent.width
    spacing: Style.space(8)
    Flow {
      id: row
      readonly property real cell: (width - 6 * spacing) / 7
      width: parent.width
      spacing: Style.space(6)
      Tile {
        width: row.cell; height: Style.space(40)
        on: pick.chosen === "auto"
        onClicked: pick.choose("auto")
        Label { anchors.centerIn: parent; text: root.strings.t("bar.autoLogo") }
      }
      Repeater {
        model: pick.ours.concat(pick.ours.concat("auto").includes(pick.chosen) ? [] : pick.chosen)
        delegate: TeamButton {
          required property string modelData
          width: row.cell; height: Style.space(40)
          abbrev: modelData
          kitFor: root.feed.kit
          on: pick.chosen === abbrev
          onClicked: pick.choose(abbrev)
        }
      }
      Tile {
        width: 2 * row.cell + row.spacing; height: Style.space(40)
        on: pick.all
        onClicked: pick.all = !pick.all
        Label {
          anchors.centerIn: parent
          text: root.strings.t("bar.allTeams") + "  " + (pick.all ? "\u{F0143}" : "\u{F0140}")
        }
      }
    }
    About {
      visible: pick.chosen === "auto" && pick.teams.length > 0
      text: root.strings.t(pick.teams.length > 1 ? "bar.autoLogoMany" : "bar.autoLogoOne")
        .arg(Teams.nickname(pick.teams[0]))
    }
    TeamGrid {
      visible: pick.all
      page: root
      picked: [pick.chosen]
      onClicked: abbrev => pick.choose(abbrev)
    }
  }

  component Icon: Item {
    id: icon
    property string name: ""
    property real size: 0
    width: size; height: size
    Label {
      anchors.centerIn: parent
      text: Settings.BAR_ICONS[icon.name] ?? ""
      font.pixelSize: icon.size * 0.9
    }
    Logo {
      // They have a margin of their own.
      anchors { fill: parent; margins: -icon.size * 0.2 }
      visible: icon.name === "logo"
      source: visible ? root.feed.kit(root.logoTeam).logo : ""
    }
  }

  // The user's bar, with the line where it goes. Each part folds away on its own.
  component Preview: Stage {
    id: screen
    readonly property string place: spots.target
    readonly property real gap: Style.space(10)
    height: Style.space(96)
    Rectangle {
      id: strip
      width: parent.width; height: Style.space(34)
      color: Commons.Color.bar.background
      Label {
        id: time
        // In the middle, or as near as there's room for.
        readonly property real middle: (parent.width - width) / 2
        visible: screen.place !== "center"
        anchors.verticalCenter: parent.verticalCenter
        x: ["left", "centerBegin"].includes(screen.place) ? Math.max(middle, line.x + line.width + screen.gap)
          : Math.min(middle, line.x - width - screen.gap)
        text: Format.timeOfDay(root.feed.now, root.locale)
        color: Commons.Color.bar.text
        muted: true
      }
      Row {
        id: line
        height: parent.height
        x: Math.max(screen.gap, Math.min(parent.width - width - screen.gap, {
          left: 0, centerBegin: time.middle - width - screen.gap, center: (parent.width - width) / 2,
          centerEnd: time.middle + time.width + screen.gap, tray: parent.width - width - Style.space(70)
        }[screen.place] ?? parent.width))
        Behavior on x { enabled: gliding.running; EaseOut { ms: 260 } }
        Part {
          id: mark
          // Something always shows, or there'd be nothing to click.
          readonly property string name: root.config.barIcon !== "none" ? root.config.barIcon
            : BarLine.join(root.parts) ? "" : "puck"
          shown: name !== ""
          length: Style.space(26)
          Icon { anchors.verticalCenter: parent.verticalCenter; name: mark.name; size: Style.space(18) }
        }
        TextPart { text: root.parts[0] }
        TextPart { text: root.parts[1] && (root.parts[0] ? " · " : "") + root.parts[1] }
        TextPart { text: root.parts[2] }
      }
    }
  }
  Timer { id: gliding; interval: 400 }
  component Part: Item {
    property bool shown: true
    property real length: 0
    width: shown ? length : 0; height: parent.height
    opacity: shown ? 1 : 0
    clip: true
    Behavior on width { EaseOut { ms: 180 } }
    Behavior on opacity { EaseOut { ms: 180 } }
  }
  component TextPart: Part {
    id: part
    property string text: ""
    shown: text !== ""
    // What it said stays while it folds away.
    onTextChanged: if (text) words.text = text
    length: words.implicitWidth
    Label { id: words; anchors.verticalCenter: parent.verticalCenter; color: Commons.Color.bar.text }
  }

  // A little bar to put it on.
  component Places: Column {
    id: places
    // Where it was just sent; the bar follows in a moment.
    property string target: root.section
    readonly property int index: Settings.BAR_SECTIONS.indexOf(target)
    property int hovered: -1
    spacing: Style.space(8)

    Rectangle {
      id: strip
      // A gap on either side of the three in the middle.
      readonly property real slot: Style.space(48)
      readonly property real gap: (width - 6 * slot) / 2
      function place(index) { return index * slot + (index > 0 ? gap : 0) + (index > 3 ? gap : 0) }
      width: parent.width; height: Style.space(36)
      radius: Style.cornerRadius
      color: Util.alpha(Commons.Color.popups.text, 0.06)

      Repeater {
        model: Settings.BAR_SECTIONS
        delegate: Item {
          id: slot
          required property string modelData
          required property int index
          x: strip.place(index)
          width: strip.slot; height: strip.height
          Rectangle {
            anchors.centerIn: parent
            width: Style.space(mouse.containsMouse ? 26 : 18); height: Style.space(4)
            radius: Style.cornerRadius
            color: Util.alpha(Commons.Color.popups.text, mouse.containsMouse ? 0.6 : 0.25)
            Behavior on width { EaseOut { ms: 120 } }
          }
          ClickArea {
            id: mouse
            onContainsMouseChanged: places.hovered = containsMouse ? slot.index : -1
            onClicked: {
              if (slot.modelData === places.target) return
              gliding.restart()
              places.target = slot.modelData
              root.moved(slot.modelData)
            }
          }
        }
      }
      Rectangle {
        visible: places.index >= 0
        x: strip.place(places.index) + Style.space(3); y: Style.space(3)
        width: strip.slot - Style.space(6); height: strip.height - Style.space(6)
        radius: Math.max(0, Style.cornerRadius - Style.space(3))
        // Solid, over the mark of the place it's on.
        color: Util.mix(Commons.Color.popups.background, Commons.Color.accent, 0.4)
        Behavior on x { enabled: gliding.running; EaseOut { ms: 260 } }
        Icon {
          anchors.centerIn: parent
          name: root.config.barIcon === "none" ? "puck" : root.config.barIcon
          size: Style.space(20)
        }
      }
    }
    About {
      horizontalAlignment: Text.AlignHCenter
      text: {
        const name = Settings.BAR_SECTIONS[places.hovered >= 0 ? places.hovered : places.index]
        return name ? root.strings.t((root.vertical ? "sideSection." : "section.") + name) : ""
      }
    }
  }
}
