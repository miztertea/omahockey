import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../data/Teams.js" as Teams
import "../../lib"
import "../../scorebug/panel"
import "../../scorebug/panel/Paint.js" as Paint

// The middle of the bracket: the Cup, the final under it, and whoever won it in
// all their colors.
Item {
  id: finale

  required property real unit
  required property var strings
  required property var feed
  required property string title
  required property var sides           // the final's, see Bracket.after
  property string about: ""             // under the title
  property string clinched: ""          // how it was won
  property var people: []               // [{ label, name, detail, photo, kit }, ...]
  property bool guessing: false
  property bool lit: false
  property color accent: Commons.Color.accent
  signal opened()

  function px(n) { return Math.round(n * unit) }
  readonly property var winner: sides.find(side => side.won)?.team ?? null
  readonly property color ink: winner ? Teams.textOn(winner.kit.primary) : Commons.Color.popups.text

  // Once for each winner, as soon as its logo is here. The others' may still be
  // on their way, and everything is made anew as they come.
  readonly property string arrived: winner?.kit.logo ? title + winner.abbrev : ""
  property string celebrated: ""
  onArrivedChanged: Qt.callLater(celebrate)
  function celebrate() {
    if (arrived === celebrated) return
    celebrated = arrived
    if (arrived) { arrival.restart(); shining.restart() }
  }

  // ---- The stage -------------------------------------------------------------

  Item {
    id: stage
    width: parent.width; height: match.y - finale.px(8)
    clip: true

    Rectangle {
      anchors.fill: parent
      color: Util.alpha(Commons.Color.popups.text, 0.05)
      border { width: 1; color: Util.alpha(Commons.Color.popups.text, 0.14) }
    }
    Canvas {
      readonly property var kit: finale.winner?.kit ?? null
      anchors.fill: parent
      visible: kit !== null
      onKitChanged: requestPaint()
      onPaint: {
        const c = getContext("2d"), { unit } = finale, lean = width * 0.07
        c.reset()
        if (!kit) return
        const middle = c.createRadialGradient(width / 2, height * 0.55, 0, width / 2, height * 0.55, width * 0.8)
        middle.addColorStop(0, Qt.lighter(kit.primary, 1.35)); middle.addColorStop(1, Qt.darker(kit.primary, 2.1))
        c.fillStyle = middle
        c.fillRect(0, 0, width, height)
        Paint.beams(c, height, lean, [0.04, 0.2, 0.62, 0.84].map(share => width * share), 2.2 * unit)
        const trim = Teams.trim(kit)
        for (const [from, wide] of [[-0.05, 6], [-0.01, 2]]) {
          Paint.slab(c, height, lean, { from: width * from + lean, to: width * from + lean + wide * unit, fill: trim })
          Paint.slab(c, height, lean, {
            from: width * (1 - from) - lean - wide * unit, to: width * (1 - from) - lean, fill: trim
          })
        }
      }
    }
    Logo {
      visible: finale.winner !== null
      anchors.centerIn: parent
      height: parent.height * 1.5; width: height * 1.5
      source: finale.winner?.kit.logo ?? ""
      opacity: 0.12
    }
    // The league's own picture of the Cup.
    Picture {
      id: cup
      bug: ({ album: finale.feed.album })
      address: "https://assets.nhle.com/logos/playoffs/png/sc-banner.png"
      anchors.horizontalCenter: parent.horizontalCenter
      y: heading.y + heading.height + finale.px(6)
      height: Math.min(parent.height - y - finale.px(10), parent.width * 0.88 * 537 / 361)
      width: height * 361 / 537
      fillMode: Image.PreserveAspectFit
      opacity: finale.winner ? 0.32 : 0.95
    }
    Logo {
      id: crest
      visible: finale.winner !== null
      anchors.horizontalCenter: parent.horizontalCenter
      y: cup.y + (cup.height - height) / 2
      height: cup.height * 0.92; width: Math.min(height * 1.5, parent.width * 0.86)
      source: finale.winner?.kit.logo ?? ""
      NumberAnimation on scale {
        id: arrival
        from: 0.9; to: 1
        duration: Style.duration(280); easing.type: Easing.OutCubic
      }
    }
    // Light across it as it's won.
    Rectangle {
      id: shine
      property real position: -0.4
      x: position * parent.width; y: -parent.height / 2
      width: finale.px(90); height: parent.height * 2
      rotation: 18
      visible: shining.running
      opacity: 0.5
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: "#00FFFFFF" }
        GradientStop { position: 0.5; color: "#FFFFFFFF" }
        GradientStop { position: 1; color: "#00FFFFFF" }
      }
      NumberAnimation on position {
        id: shining
        running: false
        from: -0.4; to: 1.3
        duration: Style.duration(900); easing.type: Easing.OutCubic
      }
    }
    Column {
      id: heading
      y: finale.px(9)
      width: parent.width
      component Line: Lettering {
        unit: finale.unit
        // Clear of the stripes.
        width: parent.width * 0.82; x: (parent.width - width) / 2
        horizontalAlignment: Text.AlignHCenter
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 8
        color: finale.ink
      }
      Line {
        text: finale.winner ? finale.strings.t("playoffs.champion").arg(finale.winner.name) : finale.title
        size: 21
        font.bold: true
      }
      Line { visible: text !== ""; text: finale.winner ? finale.title : finale.about; size: 12 }
    }
  }

  // ---- The final -------------------------------------------------------------

  Matchup {
    id: match
    y: parent.height - below.height - height
    width: parent.width; height: finale.px(88)
    unit: finale.unit
    sides: finale.sides
    named: true
    guessing: finale.guessing
    lit: finale.lit
    accent: finale.accent
    onClicked: finale.opened()
  }
  Column {
    id: below
    anchors.bottom: parent.bottom
    width: parent.width
    topPadding: children.some(child => child.visible) ? finale.px(8) : 0
    spacing: finale.px(6)
    Lettering {
      unit: finale.unit
      visible: text !== ""
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideRight
      text: finale.clinched
      size: 11.5; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7
    }
    Row {
      id: cards
      visible: finale.winner !== null && finale.people.length > 0
      width: parent.width
      spacing: finale.px(6)
      Repeater {
        model: finale.people
        delegate: Rectangle {
          id: card
          required property var modelData
          width: (cards.width - (finale.people.length - 1) * cards.spacing) / finale.people.length
          height: finale.px(52)
          color: Util.alpha(Commons.Color.popups.text, 0.08)
          clip: true
          Photo {
            id: frame
            // What it needs to know of a scorebug.
            bug: ({ album: finale.feed.album, px: finale.px, kitFor: () => card.modelData.kit })
            width: finale.px(44); height: parent.height
            team: ""
            photo: card.modelData.photo
          }
          Column {
            x: frame.width + finale.px(6)
            width: parent.width - x - finale.px(4)
            anchors.verticalCenter: parent.verticalCenter
            component Fact: Lettering {
              unit: finale.unit
              width: parent.width
              fontSizeMode: Text.HorizontalFit; minimumPixelSize: 7
              elide: Text.ElideRight
              visible: text !== ""
            }
            Fact { text: card.modelData.label; size: 9.5; color: finale.accent; font.bold: true }
            Fact { text: card.modelData.name; size: 12; font.bold: true }
            Fact { text: card.modelData.detail; size: 9.5; muted: true }
          }
        }
      }
    }
  }
}
