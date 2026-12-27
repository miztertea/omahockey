import QtQuick
import "../../data/Teams.js" as Teams
import "../../lib"
import "../parts"
import "Paint.js" as Paint

// The top of a page about one player or team: a picture on the team's colors,
// and three lines beside it.
Item {
  id: hero

  required property var bug
  required property string team
  property string photo: ""             // the team's logo without one
  property string over: ""
  property string title: ""
  property string under: ""
  property bool clickable: false
  signal clicked()

  readonly property var kit: bug.kitFor(team)
  readonly property color textColor: Teams.textOn(kit.primary)

  width: parent?.width ?? 0; height: bug.px(124)
  clip: true

  Canvas {
    readonly property color primary: hero.kit.primary
    readonly property color accent: hero.kit.accent
    anchors.fill: parent
    onPrimaryChanged: requestPaint()
    onAccentChanged: requestPaint()
    onPaint: {
      const c = getContext("2d"), px = hero.bug.px, lean = px(13), stage = picture.width + px(22)
      c.reset()
      c.beginPath(); c.roundedRect(0, 0, width, height, px(6), px(6)); c.clip()
      Paint.slab(c, height, lean, {
        from: 0, to: width, straightFrom: true, straightTo: true, fill: Paint.shaded(c, height, width, 0, primary)
      })
      Paint.beams(c, height, lean, [0.5, 0.62, 0.76].map(share => width * share), hero.bug.unit)
      Paint.slab(c, height, lean, { from: 0, to: stage, straightFrom: true, fill: "rgba(0, 0, 0, 0.28)" })
      Paint.slab(c, height, lean, { from: stage, to: stage + px(5), fill: accent })
    }
  }
  Logo {
    anchors.verticalCenter: parent.verticalCenter
    x: parent.width - width * 0.72
    height: parent.height * 1.9; width: height * 1.5
    source: hero.kit.logo
    opacity: 0.13
  }
  Item {
    id: picture
    x: hero.bug.px(8)
    width: hero.bug.px(124); height: parent.height
    Logo {
      anchors.centerIn: parent
      visible: face.status !== Image.Ready
      height: hero.bug.px(88); width: parent.width
      source: hero.kit.logo
    }
    Picture {
      id: face
      bug: hero.bug
      anchors.fill: parent
      address: hero.photo
      fillMode: Image.PreserveAspectFit
      verticalAlignment: Image.AlignBottom
    }
  }
  Column {
    x: picture.width + hero.bug.px(52)
    width: parent.width - x - hero.bug.px(12)
    anchors.verticalCenter: parent.verticalCenter
    component Line: BugText {
      bug: hero.bug
      visible: text !== ""
      width: parent.width
      elide: Text.ElideRight
      color: hero.textColor
    }
    Line { text: hero.over; size: 20; opacity: 0.85 }
    Line { text: hero.title; size: 36; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
    Line { text: hero.under; size: 19; bold: false; opacity: 0.9 }
  }
  Rectangle { anchors.fill: parent; radius: hero.bug.px(6); color: "#FFFFFF"; opacity: mouse.containsMouse ? 0.08 : 0 }
  MouseArea {
    id: mouse
    anchors.fill: parent
    visible: hero.clickable
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: hero.clicked()
  }
}
