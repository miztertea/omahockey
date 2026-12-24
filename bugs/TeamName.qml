import QtQuick
import qs.Commons
import "../Model.js" as Model

// Abbreviation with the season record (W-L-OT) tucked underneath.
Column {
  id: name
  required property var bug
  property string abbrev: ""
  property string record: ""
  property color fill: "#333333"
  property real size: record ? 38 : 44
  property real recordSize: 17
  spacing: Math.round(-3 * bug.u)
  BugText {
    bug: name.bug
    anchors.horizontalCenter: parent.horizontalCenter
    text: name.abbrev; size: name.size
    color: Model.textOn(String(name.fill))
  }
  BugText {
    bug: name.bug
    visible: name.record !== ""
    anchors.horizontalCenter: parent.horizontalCenter
    text: name.record; size: name.recordSize; bold: false
    color: Model.textOn(String(name.fill))
    opacity: 0.85
  }
}
