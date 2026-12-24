import QtQuick
import qs.Commons

// NHL logo SVGs are 960x640 with the mark padded in the middle: draw the
// whole 3:2 canvas as tall as the box so the mark itself fills it, and
// rasterize at twice the size so edges stay crisp.
Image {
  required property var bug
  property string abbrev: ""
  property real tall: 0
  height: tall * 0.98
  width: Math.round(height * 1.5)
  sourceSize.width: Math.round(width * 2)
  sourceSize.height: Math.round(height * 2)
  mipmap: true
  fillMode: Image.PreserveAspectFit
  asynchronous: true
  cache: true
  smooth: true
  source: abbrev ? bug.logoFor(abbrev) : ""
  opacity: status === Image.Ready ? 1 : 0
  Behavior on opacity { NumberAnimation { duration: Style.duration(180) } }
}
