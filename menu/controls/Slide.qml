import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One of the settings that's a number, by its key: a slider, with the value
// at the end.
Item {
  id: slide

  required property SettingsPage page
  required property string key
  required property var nameOf          // of a value
  property alias minimum: slider.minimum
  property alias maximum: slider.maximum
  property alias step: slider.step
  property alias value: slider.value
  property alias integer: slider.integer
  property alias notches: slider.tickCount
  // Where the knob is, also on its way.
  readonly property alias liveValue: slider.liveValue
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
  PanelSlider {
    id: slider
    anchors {
      left: parent.left; leftMargin: slide.page.answersAt - knobSize / 2
      right: name.left
      verticalCenter: parent.verticalCenter
    }
    height: parent.height
    trackColor: Util.alpha(Commons.Color.popups.text, 0.2)
    fillColor: Commons.Color.accent
    knobColor: slide.activeFocus ? Commons.Color.accent : Commons.Color.popups.text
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
    width: Style.space(66)
    horizontalAlignment: Text.AlignRight
    text: slide.nameOf(slider.liveValue)
    font.bold: true
  }
}
