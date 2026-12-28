import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/BarLine.js" as BarLine
import "../../lib/Bricks.js" as Bricks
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
  readonly property var mine: config.teams.slice(0, 1)
  readonly property var liveGame: Object.assign(Demo.sample(mine), {
    situation: { side: "home", kind: "PP", abbrev: mine[0] ?? "CAR", strength: "5v4", seconds: 83 },
    arena: nextGame.arena, tv: nextGame.tv
  })
  readonly property var nextGame: feed.nextGames.find(game => [game.away, game.home].includes(mine[0]))
    ?? { away: "TOR", home: mine[0] ?? "CAR", start: feed.now + 5 * 3600000, tbd: false }
  readonly property string which: live ? "barLive" : "barNext"
  readonly property var game: live ? liveGame : nextGame
  readonly property var about: ({
    teams: mine, now: feed.now, others: 2, table: feed.standings, last: feed.results[0] ?? null, strings, locale
  })
  readonly property var pieces: BarLine.pieces(config[which], game, about)

  Section {
    title: root.strings.t("bar.look")
    Segments {
      width: parent.width
      stretch: true
      options: ["next", "live"].map(value => ({ value, label: root.strings.t("barState." + value) }))
      value: root.live ? "live" : "next"
      onPicked: value => root.live = value === "live"
    }
    Preview { visible: !root.vertical; width: parent.width }
    About { visible: root.vertical; text: root.strings.t("bar.vertical") }
    BrickBox { page: root; which: root.which; game: root.game; about: root.about }
    Steps {
      page: root; key: "barFinal"; values: Settings.BAR_FINAL
      labelOf: minutes => root.timeOrOff(minutes * 60)
    }
  }

  Section {
    title: root.strings.t("bar.place")
    Places { id: spots; width: parent.width }
  }

  // The user's bar, with the line where it goes.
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
      BrickLine {
        id: line
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(screen.gap, Math.min(parent.width - width - screen.gap, {
          left: 0, centerBegin: time.middle - width - screen.gap, center: (parent.width - width) / 2,
          centerEnd: time.middle + time.width + screen.gap, tray: parent.width - width - Style.space(70)
        }[screen.place] ?? parent.width))
        Behavior on x { enabled: gliding.running; EaseOut { ms: 260 } }
        // Something always shows, or there'd be nothing to click.
        pieces: root.pieces.length ? root.pieces : [{ icon: Bricks.ICONS.puck }]; feed: root.feed
      }
    }
  }
  Timer { id: gliding; interval: 400 }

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
        Brick {
          anchors.centerIn: parent
          piece: root.pieces.find(({ icon, logo }) => icon || logo) ?? { icon: Bricks.ICONS.puck }; feed: root.feed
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
