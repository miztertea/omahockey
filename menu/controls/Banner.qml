import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../data/Teams.js" as Teams
import "../../lib"
import "../../scorebug/panel/Paint.js" as Paint

// The top of a page of settings: what it's for, the way a broadcast would put
// it up, in the top team's colors, or another's, or the theme's.
Item {
  id: banner

  required property var feed
  property string icon: ""
  property string title: ""
  property string about: ""
  property real textX: stage + Style.space(24)
  property real textW: 0                // centered in this, if it's set
  default property alias corner: corner.data

  property string team: feed.config.teams[0] ?? ""
  readonly property var kit: team ? feed.kit(team)
    : { logo: "", primary: String(Commons.Color.accent), accent: String(Commons.Color.popups.text) }
  readonly property color ink: Teams.textOn(kit.primary)
  readonly property real stage: Style.space(78)     // the dark end, with the icon

  width: parent.width; height: Style.space(76)
  clip: true

  Canvas {
    readonly property color primary: banner.kit.primary
    readonly property color trim: Teams.trim(banner.kit)
    anchors.fill: parent
    onPrimaryChanged: requestPaint()
    onTrimChanged: requestPaint()
    onPaint: {
      const c = getContext("2d"), unit = Style.space(100) / 100, lean = 9 * unit, { stage } = banner
      c.reset()
      c.beginPath(); c.roundedRect(0, 0, width, height, Style.cornerRadius, Style.cornerRadius); c.clip()
      Paint.slab(c, height, lean, {
        from: 0, to: width, straightFrom: true, straightTo: true, fill: Paint.shaded(c, height, width, 0, primary)
      })
      Paint.beams(c, height, lean, [0.52, 0.63, 0.76].map(share => width * share), unit)
      Paint.slab(c, height, lean, { from: 0, to: stage, straightFrom: true, fill: "rgba(0, 0, 0, 0.3)" })
      Paint.slab(c, height, lean, { from: stage, to: stage + 4 * unit, fill: trim })
    }
  }
  Logo {
    anchors.verticalCenter: parent.verticalCenter
    x: parent.width - width * 0.8
    height: parent.height * 2.1; width: height * 1.5
    source: banner.kit.logo
    opacity: 0.16
  }
  Logo {
    id: crest
    anchors { right: parent.right; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
    height: parent.height * 0.84; width: height * 1.5
    source: banner.kit.logo
  }
  Label {
    anchors.verticalCenter: parent.verticalCenter
    width: banner.stage
    horizontalAlignment: Text.AlignHCenter
    text: banner.icon
    color: banner.ink
    font.pixelSize: Style.font.displayLarge
  }
  Column {
    id: words
    readonly property int side: banner.textW ? Text.AlignHCenter : Text.AlignLeft
    x: banner.textX
    width: banner.textW || corner.x - x
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(2)
    Label {
      width: parent.width
      horizontalAlignment: words.side
      text: banner.title
      color: banner.ink
      font { pixelSize: Style.font.display; bold: true }
    }
    Label {
      visible: text !== ""
      width: parent.width
      horizontalAlignment: words.side
      elide: Text.ElideRight
      text: banner.about
      color: banner.ink
      opacity: 0.9
    }
  }
  Row {
    id: corner
    anchors { right: crest.left; rightMargin: Style.space(4); verticalCenter: parent.verticalCenter }
  }
}
