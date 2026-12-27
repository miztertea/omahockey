import QtQuick
import qs.Commons as Commons
import "../../lib/Format.js" as Format
import "../parts"

// One of the league's measurements, see tracked in Players.js and Clubs.js:
// what it is, how much, and how that compares, in words and as a bar.
Rectangle {
  id: meter

  required property var bug
  required property var stat
  required property string note
  required property real part           // of the bar

  readonly property var strings: bug.strings
  // Miles where the clock has its AM and PM to go with them.
  readonly property bool miles: Qt.locale(bug.locale).measurementSystem !== Locale.MetricSystem
  function number(value, decimals) { return Commons.I18n.formatNumber(value, decimals) }
  readonly property string amount: {
    const { key, value } = stat, measured = miles ? stat.imperial : stat.metric
    if (key === "speed" || key === "shot") return strings.t(miles ? "unit.mph" : "unit.kmh").arg(number(measured, 1))
    if (key === "distance") return strings.t(miles ? "unit.miles" : "unit.km").arg(number(Math.round(measured), 0))
    if (key === "zone") return strings.t("percent").arg(number(value * 100, 1))
    return key.startsWith("saved") ? Format.saves(value) : number(value, 0)
  }

  height: bug.px(62)
  radius: bug.px(6)
  color: Qt.rgba(1, 1, 1, 0.06)

  BugText {
    bug: meter.bug
    x: meter.bug.px(10); y: meter.bug.px(7)
    text: meter.strings.t("tracked." + meter.stat.key)
    maxWidth: parent.width - amountText.width - meter.bug.px(30)
    transformOrigin: Item.Left
    size: 18
    color: "#FFFFFF"
  }
  BugText {
    bug: meter.bug
    x: meter.bug.px(10); y: meter.bug.px(29)
    width: parent.width - amountText.width - meter.bug.px(30)
    elide: Text.ElideRight
    text: meter.note
    size: 17
    bold: false
    color: "#9A9A9A"
  }
  BugText {
    id: amountText
    bug: meter.bug
    anchors { right: parent.right; rightMargin: meter.bug.px(10) }
    y: meter.bug.px(11)
    text: meter.amount
    size: 32
    color: "#FFFFFF"
  }
  Rectangle {
    x: meter.bug.px(10); y: parent.height - height - meter.bug.px(6)
    width: parent.width - 2 * x; height: meter.bug.px(4); radius: height / 2
    color: Qt.rgba(1, 1, 1, 0.12)
    Rectangle {
      width: parent.width * Math.max(0.02, Math.min(1, meter.part)); height: parent.height; radius: height / 2
      color: meter.bug.gold
    }
  }
}
