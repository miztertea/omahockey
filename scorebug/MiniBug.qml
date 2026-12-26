import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../data/Game.js" as Game
import "../data/Schedule.js" as Schedule
import "../data/Teams.js" as Teams
import "../lib/Format.js" as Format

// One game as a small scorebug, for the list under the scorebug and the menu's
// schedule. The teams hug the ends and the status takes the middle.
Item {
  id: mini

  required property var entry           // see Schedule.board
  required property var strings
  required property var logoFor         // a team's logo, by its abbreviation
  property real unit: 1
  property real now: Date.now()
  property bool selected: false
  property bool themed: false           // in Omarchy's colors, not a broadcast's
  signal clicked()

  function px(n) { return Math.round(n * unit) }

  readonly property bool live: Game.isLive(entry.state)
  readonly property bool ended: Game.isFinal(entry.state)
  // Only a game that's on can go up on the scorebug.
  readonly property bool pickable: live || entry.state === "PRE"

  readonly property var popup: Commons.Color.popups
  readonly property color textColor: themed ? popup.text : "#FFFFFF"
  readonly property color dimColor: themed ? Util.alpha(popup.text, 0.7) : "#BDBDBD"
  readonly property color scoreFill: themed ? popup.text : "#F2F2F2"
  readonly property color loserFill: themed ? Util.alpha(popup.text, 0.55) : "#8E8E8E"
  readonly property color scoreColor: themed ? Qt.alpha(popup.background, 1) : "#111111"
  readonly property color markColor: themed ? Commons.Color.accent : "#F5C542"
  readonly property color fill: themed
    ? Style.normalFillFor(popup.text, Commons.Color.accent, Commons.Color.urgent) : "#1E1E1E"
  readonly property color hoverFill: themed
    ? Style.selectedFillFor(popup.text, Commons.Color.accent, Commons.Color.urgent) : "#303030"

  readonly property string status: {
    if (ended) return Format.final(entry, strings)
    if (live) {
      // Known to be on, but not heard from yet.
      if (entry.seconds < 0 || entry.period < 1) return strings.t("live")
      const period = Format.period(entry, strings)
      if (entry.intermission) return strings.t("intermission").arg(period)
      if (entry.periodType === "SO") return period
      return period + "  " + Format.clock(Schedule.secondsLeft(entry, now))
    }
    if (entry.state === "PRE") return strings.t("pregame")
    return Format.startTime(entry, strings, Commons.I18n.formatLocale)
  }

  implicitWidth: px(380)
  implicitHeight: px(34)

  Rectangle {
    id: strip
    anchors.fill: parent
    radius: mini.themed ? Math.min(Style.cornerRadius, mini.height / 2) : mini.px(5)
    color: mouse.containsMouse ? mini.hoverFill : mini.fill
    opacity: mini.ended ? 0.75 : 1

    Side { anchors.left: parent.left; team: mini.entry.away; other: mini.entry.home }
    Lettering {
      anchors.centerIn: parent
      text: mini.status
      color: mini.live ? mini.textColor : mini.dimColor
      size: 15
    }
    Side { anchors.right: parent.right; atEnd: true; team: mini.entry.home; other: mini.entry.away }
  }
  Rectangle {
    anchors.fill: parent
    visible: mini.selected
    radius: strip.radius
    color: "transparent"
    border.color: mini.markColor
    border.width: Math.max(1, mini.px(1.5))
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: mini.pickable
    hoverEnabled: true
    cursorShape: mini.pickable ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: mini.clicked()
  }

  // Logo, name and score from the outside in. Away is always on the left, as on
  // a broadcast, in every language.
  component Side: Item {
    id: side
    required property var team
    required property var other
    property bool atEnd: false
    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true
    width: name.width + score.width
    height: mini.height

    Rectangle {
      id: name
      x: side.atEnd ? score.width : 0
      width: mini.px(92); height: parent.height
      color: Teams.colors(side.team.abbrev).primary
      topLeftRadius: side.atEnd ? 0 : strip.radius; bottomLeftRadius: topLeftRadius
      topRightRadius: side.atEnd ? strip.radius : 0; bottomRightRadius: topRightRadius
      Image {
        x: side.atEnd ? parent.width - width : 0
        width: Math.round(height * 1.4); height: parent.height
        sourceSize: Qt.size(width * 2, height * 2)
        fillMode: Image.PreserveAspectFit
        mipmap: true
        asynchronous: true
        source: mini.logoFor(side.team.abbrev)
      }
      Lettering {
        x: side.atEnd ? mini.px(8) : parent.width - width - mini.px(8)
        anchors.verticalCenter: parent.verticalCenter
        text: side.team.abbrev
        color: Teams.textOn(parent.color)
        size: 17
      }
    }
    Rectangle {
      id: score
      x: side.atEnd ? 0 : name.width
      visible: mini.live || mini.ended
      width: visible ? mini.px(36) : 0; height: parent.height
      // The winner's stays bright once it's over.
      color: mini.ended && side.team.score < side.other.score ? mini.loserFill : mini.scoreFill
      Lettering {
        anchors.centerIn: parent
        text: String(side.team.score)
        color: mini.scoreColor
        size: 21
      }
    }
  }

  component Lettering: Text {
    property real size: 16
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: mini.px(size)
    font.weight: Font.DemiBold
    font.features: { "tnum": 1 }
    renderType: Text.QtRendering
  }
}
