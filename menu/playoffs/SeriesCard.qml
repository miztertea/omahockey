import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import "../../data"
import "../../data/Springs.js" as Springs
import "../../lib"
import "../../scorebug/panel"
import "../controls"

// One series over the bracket: its games, and who scored in the picked one.
Item {
  id: card

  required property real unit
  required property var strings
  required property var feed
  required property string title        // the round
  required property var games           // see Springs.js
  required property var sides           // see Bracket.after, with their kits
  required property var dayOf           // a game's day, in words
  required property var timeOf          // and a goal's time
  required property var overtime        // " 2OT", from how many
  property bool whole: false            // there's a panel for its games
  property color accent: Commons.Color.accent
  signal closed()
  signal opened(string id)

  function px(n) { return Math.round(n * unit) }
  readonly property color ink: Commons.Color.popups.text
  property int at: 0
  readonly property var game: games[at] ?? null
  // On the last one when it opens, and staying put as more are played.
  readonly property string opener: games[0]?.id ?? ""
  onOpenerChanged: at = Math.max(0, games.length - 1)
  function step(by) { at = Util.clamp(at + by, 0, Math.max(0, games.length - 1)) }

  // The keys are for it while it's open, and go back to where they were.
  property Item last: null
  onVisibleChanged: {
    if (visible) { last = Window.activeFocusItem; forceActiveFocus() } else last?.forceActiveFocus()
  }

  Lookup {
    id: goals
    traffic: card.feed.traffic
    topic: card.visible && card.game ? card.game.id : ""
    pages: id => [`${card.feed.api}gamecenter/${id}/landing`]
    read: Springs.readGoals
    minutes: 60
  }

  // The bracket stays in sight behind it, and a click there closes it.
  Rectangle {
    anchors.fill: parent
    color: Util.alpha(Commons.Color.popups.background, 0.8)
    MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: card.closed() }
  }

  Rectangle {
    id: sheet
    anchors.centerIn: parent
    width: Math.min(parent.width, card.px(860)); height: parent.height
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    border { width: 1; color: Util.alpha(card.ink, 0.3) }
    MouseArea { anchors.fill: parent }

    // ---- Who ---------------------------------------------------------------------

    Lettering {
      id: name
      unit: card.unit
      x: card.px(16); y: card.px(12)
      text: card.title
      size: 15
      font.bold: true
    }
    Lettering {
      unit: card.unit
      anchors { right: parent.right; rightMargin: card.px(14); verticalCenter: name.verticalCenter }
      text: "\u{F0156}"
      size: 19
      muted: !close.containsMouse
      ClickArea { id: close; anchors.margins: -card.px(8); onClicked: card.closed() }
    }
    Row {
      id: teams
      x: card.px(16); y: name.y + name.height + card.px(10)
      spacing: card.px(6)
      Repeater {
        model: 2
        delegate: TeamBar {
          required property int index
          unit: card.unit
          side: card.sides[index]
          named: true
          width: (sheet.width - 2 * teams.x - teams.spacing) / 2; height: card.px(46)
        }
      }
    }

    // ---- Its games ------------------------------------------------------------------

    Column {
      id: list
      x: teams.x; y: teams.y + teams.height + card.px(12)
      width: card.px(330)
      spacing: card.px(4)
      readonly property real rowH: Math.min(card.px(46), (sheet.height - y - card.px(12)) / card.games.length - spacing)
      Repeater {
        model: card.games
        delegate: Rectangle {
          id: row
          required property int index
          required property var modelData
          readonly property bool on: index === card.at
          readonly property var score: modelData.score
          readonly property int winner: score[0] > score[1] ? 0 : score[0] < score[1] ? 1 : -1
          width: list.width; height: list.rowH
          radius: Math.min(Style.cornerRadius, card.px(4))
          color: Util.alpha(card.ink, on ? 0.16 : over.containsMouse ? 0.1 : 0.05)
          Rectangle {
            width: card.px(4); height: parent.height
            color: row.winner < 0 ? "transparent" : card.sides[row.winner].team?.kit.primary ?? "transparent"
          }
          Column {
            anchors.verticalCenter: parent.verticalCenter
            x: card.px(12); width: result.x - x - card.px(6)
            Lettering {
              unit: card.unit
              text: card.strings.t("playoffs.gameNumber").arg(row.index + 1) + " · " + card.dayOf(row.modelData)
              width: parent.width; elide: Text.ElideRight
              size: 12.5
              font.bold: row.on
            }
            Lettering {
              unit: card.unit
              width: parent.width; elide: Text.ElideRight
              text: row.modelData.venue
              size: 10
              muted: true
            }
          }
          Lettering {
            id: result
            unit: card.unit
            anchors { right: parent.right; rightMargin: card.px(10); verticalCenter: parent.verticalCenter }
            text: row.score.join("–") + card.overtime(row.modelData.overtimes)
            size: 16
            font.bold: true
          }
          ClickArea { id: over; onClicked: card.at = row.index }
        }
      }
    }

    // ---- Who scored -------------------------------------------------------------------

    ListView {
      id: scorers
      x: list.x + list.width + card.px(14); y: list.y
      width: sheet.width - x - teams.x
      height: sheet.height - y - card.px(12) - (more.visible ? more.height + card.px(8) : 0)
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      spacing: card.px(4)
      model: goals.value ?? []
      ScrollBar.vertical: ScrollMark { thickness: card.px(4); color: Util.alpha(card.ink, 0.35) }
      delegate: Item {
        id: goal
        required property var modelData
        readonly property int side: card.sides[0].team?.abbrev === modelData.team ? 0 : 1
        readonly property var team: card.sides[side].team
        readonly property var plain: ({ logo: "", primary: "#333333", accent: "#333333" })
        readonly property int home: card.game?.home ?? 0
        width: scorers.width - card.px(10); height: card.px(44)
        Rectangle { anchors.fill: parent; color: Util.alpha(card.ink, 0.05) }
        Photo {
          id: face
          // What it needs to know of a scorebug.
          bug: ({ album: card.feed.album, px: card.px, kitFor: () => goal.team?.kit ?? goal.plain })
          width: card.px(46); height: parent.height
          team: ""
          photo: goal.modelData.photo
        }
        Column {
          x: face.width + card.px(9); width: when.x - x - card.px(6)
          anchors.verticalCenter: parent.verticalCenter
          Lettering {
            unit: card.unit
            width: parent.width; elide: Text.ElideRight
            text: goal.modelData.name
            size: 13
            font.bold: true
          }
          Lettering {
            unit: card.unit
            width: parent.width; elide: Text.ElideRight
            text: goal.modelData.assists.length
              ? card.strings.t("goal.assists").arg(goal.modelData.assists.join(", "))
              : card.strings.t("goal.alone")
            size: 10
            muted: true
          }
        }
        Lettering {
          id: when
          unit: card.unit
          anchors { right: now.left; rightMargin: card.px(12); verticalCenter: parent.verticalCenter }
          text: card.timeOf(goal.modelData)
          size: 11
          muted: true
        }
        Lettering {
          id: now
          unit: card.unit
          anchors { right: parent.right; rightMargin: card.px(10); verticalCenter: parent.verticalCenter }
          // The league has the visitors first, and the bracket whoever is on top.
          text: (goal.home ? goal.modelData.score : goal.modelData.score.slice().reverse()).join("–")
          size: 16
          font.bold: true
        }
      }
    }
    Lettering {
      unit: card.unit
      visible: goals.value !== null && scorers.count === 0
      x: scorers.x; y: scorers.y + card.px(10); width: scorers.width
      wrapMode: Text.WordWrap
      text: card.strings.t("playoffs.noGoals")
      muted: true
    }
    TextButton {
      id: more
      visible: card.whole && card.game !== null
      anchors { right: parent.right; rightMargin: teams.x; bottom: parent.bottom; bottomMargin: card.px(12) }
      text: card.strings.t("playoffs.everything")
      onClicked: card.opened(card.game.id)
    }
  }
}
