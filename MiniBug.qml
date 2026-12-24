import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model
import "League.js" as League

// One game as a small scorebug, for the list under the scorebug and the bar's
// card. entry comes from League.mini. The ends hug the sides; the status
// takes the middle.
Item {
  id: mini

  property var entry: null
  property var strings: null
  property var logoFor: function(abbrev) { return "" }
  property real unit: 1
  property real now: Date.now()
  property bool selected: false
  // In Omarchy's colors, for the bar's card. The scorebug's own list keeps
  // the broadcast look.
  property bool themed: false
  // Only a game that's on can go up on the scorebug.
  readonly property bool pickable: !!entry && (live || entry.state === "PRE")
  signal clicked()

  readonly property real u: unit
  readonly property bool live: !!entry && Model.isLive(entry.state)
  readonly property bool ended: !!entry && Model.isFinal(entry.state)
  readonly property bool scored: live || ended

  implicitHeight: Math.round(34 * u)
  implicitWidth: Math.round(380 * u)

  readonly property color textColor: themed ? Commons.Color.popups.text : "#FFFFFF"
  readonly property color dimText: themed ? Commons.Util.alpha(Commons.Color.popups.text, 0.7) : "#BDBDBD"
  readonly property color scoreFill: themed ? Commons.Color.popups.text : "#F2F2F2"
  readonly property color loserFill: themed ? Commons.Util.alpha(Commons.Color.popups.text, 0.55) : "#8E8E8E"
  readonly property color scoreText: themed ? Qt.alpha(Commons.Color.popups.background, 1) : "#111111"
  readonly property color markColor: themed ? Commons.Color.accent : "#F5C542"
  readonly property color fillColor: themed
    ? Style.normalFillFor(Commons.Color.popups.text, Commons.Color.accent, Commons.Color.urgent) : "#1E1E1E"
  readonly property color hoverColor: themed
    ? Style.selectedFillFor(Commons.Color.popups.text, Commons.Color.accent, Commons.Color.urgent) : "#303030"

  function t(key) { return strings ? strings.t(key) : key }

  function periodName() {
    var key = Model.periodKey(entry)
    return key === "period.otN" ? t(key).arg(entry.period - entry.maxRegulation) : t(key)
  }

  readonly property string status: {
    if (!entry) return ""
    if (ended) {
      if (entry.periodType === "REG") return t("final")
      return t("finalExtra").arg(entry.period > 0 ? periodName() : t(entry.periodType === "SO" ? "period.so" : "period.ot"))
    }
    if (live) {
      // Known to be on, but not heard from yet.
      if (entry.seconds < 0 || entry.period < 1) return t("live")
      if (entry.intermission) return t("intermission").arg(periodName())
      if (entry.periodType === "SO") return periodName()
      return periodName() + "  " + Model.mmss(League.clockNow(entry, now))
    }
    if (entry.state === "PRE") return t("pregame")
    if (entry.tbd) return t("tbd")
    return League.plainSpaces(new Date(entry.start).toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), Locale.ShortFormat))
  }

  Rectangle {
    id: strip
    anchors.fill: parent
    radius: mini.themed ? Math.min(Style.cornerRadius, mini.height / 2) : Math.round(5 * u)
    color: mouse.containsMouse && mini.pickable ? mini.hoverColor : mini.fillColor
    opacity: mini.ended ? 0.75 : 1

    Side { id: awaySide; anchors.left: parent.left; team: mini.entry ? mini.entry.away : null; other: mini.entry ? mini.entry.home : null }
    MiniText {
      anchors.centerIn: parent
      text: mini.status
      color: mini.live ? mini.textColor : mini.dimText
      size: 15
    }
    Side { id: homeSide; anchors.right: parent.right; atEnd: true; team: mini.entry ? mini.entry.home : null; other: mini.entry ? mini.entry.away : null }
  }
  Rectangle {
    anchors.fill: parent
    visible: mini.selected
    radius: strip.radius
    color: "transparent"
    border.color: mini.markColor
    border.width: Math.max(1, Math.round(1.5 * u))
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: mini.pickable
    cursorShape: mini.pickable ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: mini.clicked()
  }

  // Logo, name, score from the outside in. Broadcast order: away is always
  // on the left, in every language.
  component Side: Item {
    id: side
    property var team: null
    property var other: null
    property bool atEnd: false
    readonly property string abbrev: team ? team.abbrev : ""
    readonly property string fill: Model.colorsFor(abbrev).p
    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true
    width: block.width + score.width
    height: mini.height

    Rectangle {
      id: block
      x: side.atEnd ? score.width : 0
      width: Math.round(92 * mini.u); height: parent.height
      color: side.fill
      topLeftRadius: side.atEnd ? 0 : strip.radius; bottomLeftRadius: topLeftRadius
      topRightRadius: side.atEnd ? strip.radius : 0; bottomRightRadius: topRightRadius
      Image {
        x: side.atEnd ? parent.width - width : 0
        height: parent.height; width: Math.round(height * 1.4)
        sourceSize.width: Math.round(width * 2); sourceSize.height: Math.round(height * 2)
        fillMode: Image.PreserveAspectFit
        asynchronous: true; mipmap: true
        source: side.abbrev ? mini.logoFor(side.abbrev) : ""
      }
      MiniText {
        anchors.verticalCenter: parent.verticalCenter
        x: side.atEnd ? Math.round(8 * mini.u) : parent.width - width - Math.round(8 * mini.u)
        text: side.abbrev
        color: Model.textOn(side.fill)
        size: 17
      }
    }
    Rectangle {
      id: score
      x: side.atEnd ? 0 : block.width
      visible: mini.scored
      width: mini.scored ? Math.round(36 * mini.u) : 0; height: parent.height
      // The winner's score stays bright once it's over.
      color: mini.ended && side.team && side.other && side.team.score < side.other.score ? mini.loserFill : mini.scoreFill
      MiniText { anchors.centerIn: parent; text: side.team ? String(side.team.score) : ""; color: mini.scoreText; size: 21 }
    }
  }

  component MiniText: Text {
    property real size: 16
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: Math.round(size * mini.u)
    font.weight: Font.DemiBold
    font.features: { "tnum": 1 }
    renderType: Text.QtRendering
  }
}
