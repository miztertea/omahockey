import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../../lib/Skins.js" as Skins

// Every spring since the league began, each as who won it. Scroll, drag, or
// click one.
Item {
  id: timeline

  required property real unit
  required property var strings
  required property int first
  required property int last
  required property int year
  required property var champions       // by year, see History.qml
  required property var kitOf           // of one of those
  property color accent: Commons.Color.accent
  signal picked(int year)

  function px(n) { return Math.round(n * unit) }
  readonly property color ink: Commons.Color.popups.text

  // By decade, for a big jump.
  Row {
    id: decades
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: timeline.px(2)
    Repeater {
      model: Math.floor(timeline.last / 10) - Math.floor(timeline.first / 10) + 1
      delegate: Item {
        id: decade
        required property int index
        readonly property int start: 10 * (Math.floor(timeline.first / 10) + index)
        readonly property bool on: Math.floor(timeline.year / 10) * 10 === start
        width: name.implicitWidth + timeline.px(20); height: timeline.px(20)
        Lettering {
          id: name
          unit: timeline.unit
          anchors.centerIn: parent
          text: timeline.strings.t("playoffs.decade").arg(decade.start)
          size: 12
          color: decade.on ? timeline.accent : timeline.ink
          font.bold: decade.on
          muted: !decade.on && !point.containsMouse
        }
        ClickArea {
          id: point
          onClicked: timeline.picked(Util.clamp(decade.start, timeline.first, timeline.last))
        }
      }
    }
  }

  ListView {
    id: list
    y: decades.height + timeline.px(2)
    width: parent.width; height: parent.height - y
    orientation: ListView.Horizontal
    model: timeline.last - timeline.first + 1
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    currentIndex: timeline.year - timeline.first
    // The picked one stays in the middle, as far as there are others.
    preferredHighlightBegin: (width - timeline.px(58)) / 2; preferredHighlightEnd: preferredHighlightBegin
    highlightRangeMode: ListView.ApplyRange
    highlightMoveDuration: Style.duration(260); highlightMoveVelocity: -1
    // The menu gets wider for this page, after the list has found its place.
    onWidthChanged: Qt.callLater(settle)
    onCountChanged: Qt.callLater(settle)
    function settle() { positionViewAtIndex(currentIndex, ListView.Center) }
    WheelHandler {
      acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
      onWheel: event => {
        const by = event.angleDelta.y || event.angleDelta.x
        list.contentX = Util.clamp(list.contentX - by * 0.8, list.originX,
          list.originX + Math.max(0, list.contentWidth - list.width))
      }
    }

    delegate: Item {
      id: spring
      required property int index
      readonly property int year: timeline.first + index
      readonly property bool on: year === timeline.year
      readonly property var champion: timeline.champions[year] ?? null
      readonly property var kit: champion ? timeline.kitOf(champion) : null
      width: timeline.px(58); height: list.height
      Rectangle {
        id: tile
        anchors.horizontalCenter: parent.horizontalCenter
        y: spring.on ? 0 : timeline.px(4)
        width: timeline.px(spring.on ? 56 : 50); height: timeline.px(spring.on ? 40 : 33)
        radius: Math.min(Style.cornerRadius, Style.space(4))
        color: spring.kit ? Qt.darker(spring.kit.primary, 1.25) : Util.alpha(timeline.ink, 0.08)
        border.width: spring.on ? Math.max(1, timeline.px(2)) : 0
        border.color: Skins.GOLD
        opacity: spring.on || mouse.containsMouse ? 1 : 0.72
        Logo {
          anchors { fill: parent; margins: timeline.px(2) }
          source: spring.kit?.logo ?? ""
        }
        // This season's, or a year without a winner.
        Lettering {
          unit: timeline.unit
          visible: !spring.kit
          anchors.centerIn: parent
          text: spring.year === timeline.last ? "\u{F0538}" : "—"
          size: 17
          muted: true
        }
      }
      Lettering {
        unit: timeline.unit
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        text: spring.year
        size: spring.on ? 13 : 11
        font.bold: spring.on
        muted: !spring.on
      }
      ClickArea { id: mouse; onClicked: timeline.picked(spring.year) }
    }
  }
}
