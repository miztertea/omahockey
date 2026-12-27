import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A slider with its value beside it, for a page of settings.
Item {
  id: slide

  required property Flickable scroller  // what the page scrolls in
  required property var nameOf          // of a value
  property alias minimum: slider.minimum
  property alias maximum: slider.maximum
  property alias step: slider.step
  property alias value: slider.value
  // Where the knob is, also on its way.
  readonly property alias liveValue: slider.liveValue
  signal moved(real value)
  signal released(real value)

  width: parent.width
  height: Style.space(28)

  PanelSlider {
    id: slider
    anchors.left: parent.left; anchors.right: name.left
    anchors.verticalCenter: parent.verticalCenter
    height: parent.height
    trackColor: Util.alpha(Commons.Color.popups.text, 0.2)
    fillColor: Commons.Color.accent
    knobColor: Commons.Color.popups.text
    onMoved: value => slide.moved(value)
    onReleased: value => slide.released(value)
  }
  // The wheel is for the page when that scrolls: passing over the slider on
  // the way down shouldn't change it.
  Item {
    anchors.fill: slider
    WheelScroll { flickable: slide.scroller; enabled: slide.scroller.interactive }
  }
  Label {
    id: name
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(52)
    horizontalAlignment: Text.AlignRight
    text: slide.nameOf(slider.liveValue)
  }
}
