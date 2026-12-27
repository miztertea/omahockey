import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../data/Teams.js" as Teams
import "../../lib"

// Half of a series: a team on its color, and how many it has won.
Item {
  id: bar

  required property real unit
  required property var side            // see Bracket.after, with a kit
  property bool named: false            // by name, where there's room for it
  readonly property bool tight: width < px(110)
  property bool lock: false             // in for sure, while others aren't
  function px(n) { return Math.round(n * unit) }

  readonly property var team: side.team
  readonly property color ink: team ? Teams.textOn(team.kit.primary) : Commons.Color.popups.text
  readonly property real slant: height * 0.22

  clip: true
  opacity: side.lost ? 0.55 : 1
  Behavior on opacity { NumberAnimation { duration: Style.duration(240) } }

  Rectangle {
    anchors.fill: parent
    color: Util.alpha(Commons.Color.popups.text, 0.07)
  }
  Rectangle {
    visible: bar.team !== null
    anchors.fill: parent
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Qt.lighter(coat.primary, 1.1) }
      GradientStop { position: 1; color: Qt.darker(coat.primary, 1.8) }
    }
  }
  QtObject { id: coat; readonly property color primary: bar.team?.kit.primary ?? "transparent" }

  // The light end, with the logo over its edges.
  Logo {
    id: logo
    visible: bar.team !== null
    x: bar.named ? bar.px(4) : -bar.px(1)
    anchors.verticalCenter: parent.verticalCenter
    height: parent.height * 1.18; width: Math.min(height * 1.32, bar.width * (bar.tight ? 0.34 : 0.4))
    source: bar.team?.kit.logo ?? ""
  }
  Lettering {
    unit: bar.unit
    x: bar.team ? logo.x + logo.width + bar.px(bar.named ? 8 : bar.tight ? 1 : 3) : bar.px(10)
    width: score.x - x
    anchors.verticalCenter: parent.verticalCenter
    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8
    elide: Text.ElideRight
    text: !bar.team ? bar.side.seed : bar.named ? bar.team.name : bar.team.abbrev
    size: bar.height / bar.unit * (bar.tight ? 0.34 : bar.named ? 0.46 : 0.42)
    color: bar.ink
    font.bold: bar.team !== null
    opacity: bar.team ? 1 : 0.6
  }
  // Out of the way of the number.
  Item {
    id: score
    x: parent.width - width; width: parent.height * (bar.tight ? 0.72 : bar.named ? 1.02 : 0.86); height: parent.height
    visible: bar.side.playing || bar.lock
    Rectangle {
      x: bar.slant; width: parent.width * 1.4; height: parent.height * 1.6
      anchors.verticalCenter: parent.verticalCenter
      rotation: 12
      color: bar.side.won ? "#FFFFFF" : Qt.rgba(0, 0, 0, 0.55)
    }
    Lettering {
      unit: bar.unit
      anchors { centerIn: parent; horizontalCenterOffset: bar.slant * 0.8 }
      text: bar.lock ? "\u{F033E}" : Commons.I18n.formatNumber(bar.side.wins)
      size: bar.height / bar.unit * (bar.lock ? 0.42 : 0.62)
      color: bar.side.won ? "#111111" : "#FFFFFF"
      font.bold: true
    }
  }
  Lettering {
    unit: bar.unit
    visible: bar.team !== null && !score.visible
    anchors { right: parent.right; rightMargin: bar.px(8) }
    anchors.verticalCenter: parent.verticalCenter
    text: bar.side.seed
    size: 10.5
    color: bar.ink
    opacity: 0.8
  }
}
