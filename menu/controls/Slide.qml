import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One of the settings that's a number, by its key: a slider, with the value
// at the end. It turns yellow at the value we suggest, which has a mark.
Item {
  id: slide

  required property var page             // a SettingsPage, or see HookBox.qml
  required property string key
  required property var nameOf          // of a value
  required property real suggested
  property bool centered: false         // filled from the middle, not from the start
  property alias minimum: slider.minimum
  property alias maximum: slider.maximum
  property alias step: slider.step
  property alias value: slider.value
  property alias integer: slider.integer
  property alias notches: slider.tickCount
  // Where the knob is, also on its way.
  readonly property alias liveValue: slider.liveValue
  readonly property bool ideal: nameOf(liveValue) === nameOf(suggested)
  readonly property color tone: ideal ? Commons.Color.warning : Commons.Color.accent
  signal moved(real value)
  signal released(real value)

  width: parent.width
  height: Style.space(28)
  activeFocusOnTab: true
  Keys.onPressed: event => {
    const step = { [Qt.Key_Left]: -slider.step, [Qt.Key_Right]: slider.step }[Util.readingKey(event)]
    if (!step) return
    event.accepted = true
    released(Math.max(slider.minimum, Math.min(slider.maximum, slider.value + step)))
  }

  Label {
    text: slide.page.strings.t("option." + slide.key)
    anchors.verticalCenter: parent.verticalCenter
  }
  // Where a value is along the slider.
  function spot(value) {
    const part = (value - slider.minimum) / slider.range
    return slider.x + slider.knobSize / 2 + (slider.width - slider.knobSize) * (slider.mirrored ? 1 - part : part)
  }
  Rectangle {
    readonly property real middle: slide.spot((slider.minimum + slider.maximum) / 2)
    readonly property real knob: slide.spot(slider.liveValue)
    visible: slide.centered
    x: Math.min(middle, knob); width: Math.abs(knob - middle)
    anchors.verticalCenter: parent.verticalCenter
    height: slider.trackHeight
    color: slide.tone
  }
  Rectangle {
    x: Math.round(slide.spot(slide.suggested) - width / 2)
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
    knobColor: slide.ideal || slide.activeFocus ? slide.tone : Commons.Color.popups.text
    tickColor: Commons.Color.popups.background
    onMoved: value => slide.moved(value)
    onReleased: value => slide.released(value)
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
    text: slide.nameOf(slider.liveValue)
    color: slide.ideal ? slide.tone : Commons.Color.popups.text
    font.bold: true
  }
}
