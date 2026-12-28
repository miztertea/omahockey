import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One of the settings that's a number, by its key: a slider, with the value at
// the end. The one we suggest is always in the middle, where it turns yellow, and
// each side has what's under or over it, however much that is.
Item {
  id: slide

  required property var page             // a SettingsPage, or see HookBox.qml
  required property string key
  required property var nameOf          // of a value
  required property real suggested
  property bool centered: false         // filled from the middle, not from the start
  property real minimum: 0
  required property real maximum
  property real step: 1
  required property real value
  property alias notches: slider.tickCount
  // Where the knob is, also on its way.
  readonly property real liveValue: valueAt(slider.liveValue)
  readonly property bool ideal: nameOf(liveValue) === nameOf(suggested)
  readonly property color tone: ideal ? Commons.Color.warning : Commons.Color.accent
  signal moved(real value)
  signal released(real value)

  // Between a value and its place, from -1 to 1.
  readonly property real under: Math.max(step, suggested - minimum)
  readonly property real over: Math.max(step, maximum - suggested)
  function placeOf(value) { return (value - suggested) / (value < suggested ? under : over) }
  function valueAt(place) { return snapped(suggested + place * (place < 0 ? under : over)) }
  function stepped(way) { return snapped(value + way * step) }
  // To a whole number of steps, without the crumbs.
  function snapped(value) {
    return Math.max(minimum, Math.min(maximum, Number((Math.round(value / step) * step).toFixed(2))))
  }

  width: parent.width
  height: Style.space(28)
  activeFocusOnTab: true
  Keys.onPressed: event => {
    const way = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1 }[Util.readingKey(event, true)]
    if (!way) return
    event.accepted = true
    released(stepped(way))
  }

  CursorSurface {
    anchors { fill: parent; leftMargin: -Style.space(6); rightMargin: -Style.space(6) }
    foreground: Commons.Color.popups.text
    hasCursor: slide.activeFocus
  }
  Label {
    text: slide.page.strings.t("option." + slide.key)
    anchors { left: parent.left; verticalCenter: parent.verticalCenter }
  }
  readonly property real middle: slider.x + slider.width / 2
  Rectangle {
    readonly property real knob: slide.middle
      + (slider.width - slider.knobSize) / 2 * slider.liveValue * (slider.mirrored ? -1 : 1)
    visible: slide.centered
    x: Math.min(slide.middle, knob); width: Math.abs(knob - slide.middle)
    anchors.verticalCenter: parent.verticalCenter
    height: slider.trackHeight
    color: slide.tone
  }
  Rectangle {
    x: Math.round(slide.middle - width / 2)
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(2); height: Style.space(14)
    color: Commons.Color.warning
  }
  PanelSlider {
    id: slider
    anchors {
      left: parent.left; leftMargin: slide.page.answersAt - knobSize / 2
      right: name.left
      verticalCenter: parent.verticalCenter
    }
    height: parent.height
    trackColor: slide.ideal ? Util.alpha(slide.tone, 0.45) : Util.alpha(Commons.Color.popups.text, 0.2)
    fillColor: slide.centered ? "transparent" : slide.tone
    knobColor: slide.ideal ? slide.tone : Commons.Color.popups.text
    tickColor: Commons.Color.popups.background
    minimum: -1; maximum: 1
    value: slide.placeOf(slide.value)
    // The wheel goes a step at a time too.
    onMoved: place => {
      liveValue = slide.placeOf(dragging ? slide.valueAt(place) : slide.stepped(Math.sign(place - value)))
      slide.moved(slide.liveValue)
    }
    onReleased: slide.released(slide.liveValue)
  }
  // Dragging it doesn't drag the page along.
  Binding {
    target: slide.page.scroller; property: "interactive"; value: false
    when: slider.dragging && slide.page.scroller !== null
  }
  // The wheel is for the page when that scrolls: passing over the slider on
  // the way down shouldn't change it.
  Item {
    anchors.fill: slider
    WheelScroll { flickable: slide.page.scroller; enabled: slide.page.scroller?.interactive ?? false }
  }
  Label {
    id: name
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(76)
    horizontalAlignment: Text.AlignRight
    fontSizeMode: Text.HorizontalFit; minimumPixelSize: 8
    text: slide.nameOf(slide.liveValue)
    color: slide.ideal ? slide.tone : Commons.Color.popups.text
    font.bold: true
  }
}
