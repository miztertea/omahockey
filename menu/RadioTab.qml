import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../data/Game.js" as Game
import "../data/Schedule.js" as Schedule
import "../data/Teams.js" as Teams
import "../lib"
import "../lib/Format.js" as Format
import "../lib/Skins.js" as Skins
import "controls"

// The radio: the game that's on it, or your top team's, with the player and the
// play-by-play under it, beside what else is on the air and what's coming up.
Row {
  id: root

  required property var strings
  required property var feed
  required property var radio           // the Tuner
  property bool onAir: false            // you can hear it
  property var levels: []               // how loud, see Radio.qml
  property real room: Infinity          // how tall it can be
  signal picked(string id)
  signal rung(string id)                // its bell
  signal listened(string id, string side)

  // ---- Which game ----------------------------------------------------------

  readonly property var broadcasts: Schedule.onAir(feed.games, feed.config, feed.now)
  readonly property var game: (radio.busy ? feed.find(radio.game) : null)
    ?? feed.activeGames[0] ?? feed.nextGames[0] ?? broadcasts[0] ?? null
  function lineOf(game) { return Schedule.line(game, feed.readings[game.id] ?? feed.others[game.id]) }
  // Whose play-by-play to read, with nothing on.
  // By id: with new readings the games are new ones, and not all at once.
  readonly property string eyed: isOnAir(game) ? game.id : ""
  function isOnAir(game) { return broadcasts.some(({ id }) => id === game?.id) }
  readonly property var plays: feed.calls[game?.id] ?? []
  // Room is kept for those of a live game, which take a moment to come.
  readonly property bool called: plays.length > 0 || playable && Game.isLive(lineOf(game).state)
  readonly property bool playable: eyed !== "" || radio.busy
  readonly property var coming: feed.nextGames.filter(next => next.id !== game?.id && !isOnAir(next))

  // The whole page is dressed as the team you listen to: see Menu.
  readonly property string team: radio.team || (game
    ? game[Teams.topSide({ away: { abbrev: game.away }, home: { abbrev: game.home } }, feed.config.teams)] : "")
  readonly property var skin: team ? feed.kit(team) : null
  readonly property color accent: Skins.accentOn(skin, Commons.Color)

  // How many rows go in that much space, and how tall that makes each.
  readonly property real gap: Style.space(4)
  function rowsIn(space) { return Math.max(1, Math.floor((space + gap) / (Style.space(38) + gap))) }
  function rowIn(space) { return Math.floor((space + gap) / rowsIn(space)) - gap }

  // Whether it was one of ours.
  function press(event) {
    if (event.key !== Qt.Key_Space || !playable) return false
    listened(game.id, "")
    return true
  }

  spacing: Style.space(16)
  height: Math.min(room, Style.space(640))

  SystemClock { id: clock; enabled: root.visible && root.broadcasts.some(({ state }) => Game.isLive(state)) }

  Column {
    id: booth
    width: Math.round((root.width - root.spacing) * 0.62)
    spacing: Style.space(12)

    Loader {
      active: root.game !== null
      visible: active
      width: parent.width
      sourceComponent: Matchup {
        line: root.lineOf(root.game)
        strings: root.strings
        feed: root.feed
        now: clock.date.getTime()
        onPicked: root.picked(root.game.id)
      }
    }
    Console { id: player; visible: root.game !== null; width: parent.width }
    Section {
      id: calls
      readonly property real inside: root.height - y - 2 * inset - Style.space(34)
      title: root.strings.t(root.called ? "radio.plays" : "schedule.coming")
      accent: root.accent
      PlayList { visible: root.called; width: parent.width; height: calls.inside }
      Coming { visible: !root.called; space: calls.inside }
    }
  }

  Column {
    width: root.width - root.spacing - booth.width
    spacing: Style.space(12)

    Section {
      id: live
      // Every game there is, however many: sixteen is the most the league plays.
      readonly property real each: (root.height - Style.space(80)) / Math.max(1, root.broadcasts.length)
      title: root.strings.t("radio.playing")
      accent: root.accent
      Column {
        width: parent.width
        spacing: Style.space(6)
        Repeater {
          model: ScriptModel { values: root.broadcasts.map(root.lineOf); objectProp: "id" }
          delegate: GameRow {
            required property var modelData
            entry: modelData
            strings: root.strings
            feed: root.feed
            unit: Math.min(width / 380, (live.each - Style.space(6)) / 34)
            now: clock.date.getTime()
            selected: root.radio.busy && modelData.id === root.radio.game
            onPicked: root.listened(modelData.id, "")
            onRung: root.rung(modelData.id)
          }
        }
        About { text: root.strings.t(root.broadcasts.length ? "radio.pick" : "radio.nobody") }
      }
    }
    Section {
      id: next
      readonly property real inside: root.height - live.height - parent.spacing - 2 * inset - Style.space(34)
      visible: root.called && root.coming.length > 0 && inside >= Style.space(38)
      title: root.strings.t("schedule.coming")
      accent: root.accent
      Coming { narrow: true; space: next.inside }
    }
  }

  // ---- Parts ---------------------------------------------------------------

  // As many of the next games as there's room for.
  component Coming: Column {
    id: list
    property real space: 0
    property bool narrow: false
    width: parent.width
    spacing: root.gap
    Repeater {
      model: ScriptModel {
        values: list.visible ? root.coming.slice(0, root.rowsIn(list.space)) : []
        objectProp: "id"
      }
      delegate: NextRow {
        required property var modelData
        width: parent.width; height: root.rowIn(list.space)
        narrow: list.narrow
        game: modelData
        strings: root.strings
        feed: root.feed
        onClicked: root.picked(game.id)
        onRung: root.rung(game.id)
      }
    }
    About {
      visible: !root.coming.length
      text: root.strings.t(root.feed.following ? "schedule.none" : "schedule.noTeams")
    }
  }

  // The sound itself, what's on, the two booths and the switch.
  component Console: Card {
    id: desk
    height: Style.space(64)

    Row {
      id: meter
      // From the middle out, low to high.
      readonly property var bands: [4, 3, 2, 1, 0, 1, 2, 3, 4]
      x: Style.space(16)
      height: parent.height
      spacing: Style.space(4)
      Repeater {
        model: meter.bands
        delegate: Rectangle {
          required property int modelData
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(6); radius: width / 2
          height: width + (desk.height - Style.space(28)) * (root.levels[modelData] ?? 0)
          color: root.onAir ? root.accent : Util.alpha(Commons.Color.popups.text, 0.3)
          Behavior on height { NumberAnimation { duration: Style.duration(110) } }
        }
      }
    }
    Lines {
      anchors {
        left: meter.right; leftMargin: Style.space(16); right: booths.left; rightMargin: Style.space(12)
        verticalCenter: parent.verticalCenter
      }
      over: root.strings.t("radio.team").arg(root.team)
      under: root.strings.t("radio." + (root.radio.trouble || (root.onAir ? "playing" : root.radio.on ? "tuning"
        : root.playable ? "off" : "later")))
    }
    Row {
      id: booths
      anchors { right: parent.right; rightMargin: Style.space(14); verticalCenter: parent.verticalCenter }
      spacing: Style.space(10)
      visible: root.playable
      TextButton {
        visible: root.radio.failure !== ""
        text: root.strings.t("openInBrowser")
        onClicked: root.radio.openInBrowser()
      }
      Segments {
        options: ["away", "home"].map(side => ({ value: side, label: root.game?.[side] ?? "" }))
        value: root.radio.busy ? root.radio.side : ""
        accent: root.accent
        onPicked: side => { if (!root.radio.on || side !== root.radio.side) root.listened(root.game.id, side) }
      }
      TextButton {
        text: root.strings.t(root.radio.on ? "radio.stop" : "radio.listen")
        onClicked: root.listened(root.game.id, "")
      }
    }
  }

  // Newest first, and back to the opening faceoff.
  component PlayList: ListView {
    id: list
    clip: true
    spacing: root.gap
    boundsBehavior: Flickable.StopAtBounds
    // A play that's corrected keeps its row.
    model: ScriptModel { values: root.plays; objectProp: "id" }
    ScrollBar.vertical: ScrollMark { color: Util.alpha(Commons.Color.popups.text, 0.35) }
    add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Style.duration(180) } }

    delegate: Rectangle {
      id: row
      required property var modelData
      readonly property var words: Format.play(modelData, root.strings)
      readonly property bool isGoal: modelData.kind === "goal"
      readonly property var kit: root.feed.kit(modelData.team)
      width: list.width - Style.space(12); height: root.rowIn(list.height)
      radius: Style.cornerRadius
      color: isGoal ? kit.primary : Util.alpha(Commons.Color.popups.text, modelData.team ? 0.06 : 0)

      Rectangle {
        visible: row.modelData.kind === "penalty"
        width: Style.space(3); height: parent.height
        color: "#F2A324"
      }
      TeamBadge {
        id: badge
        visible: row.modelData.team !== ""
        x: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        width: Style.space(45); height: Style.space(30)
        abbrev: row.modelData.team
        kitFor: root.feed.kit
      }
      Row {
        anchors {
          left: badge.right; leftMargin: Style.space(12); right: when.left; rightMargin: Style.space(8)
          verticalCenter: parent.verticalCenter
        }
        spacing: Style.space(10)
        Label {
          id: title
          text: row.words[0]
          color: when.color
          font.bold: row.modelData.team !== ""
        }
        Label {
          width: parent.width - title.width - parent.spacing
          elide: Text.ElideRight
          text: row.words[1]
          color: when.color
          muted: true
        }
      }
      Label {
        id: when
        anchors { right: parent.right; rightMargin: Style.space(10); verticalCenter: parent.verticalCenter }
        text: Format.goalTime(row.modelData, root.strings)
        color: row.isGoal ? Teams.textOn(row.kit.primary) : Commons.Color.popups.text
        font.pixelSize: Style.font.bodySmall
      }
    }
  }
}
