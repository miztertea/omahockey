import QtQuick
import qs.Commons
import "../../lib"
import "../../lib/Format.js" as Format

// Power play, empty net or delayed penalty: a tab that slides out from under
// the team with the edge, or the middle of the strip when nobody has it.
Rectangle {
  id: tab

  required property var bug
  readonly property Item strip: bug.stripItem
  readonly property var shape: bug.shape
  readonly property var situation: bug.situation
  readonly property bool shown: !!situation && !!shape
  readonly property string side: situation ? situation.side : ""

  // How far below the top of the strip it reaches, or above its bottom.
  readonly property real reach: !shown ? 0
    : (bug.low ? strip.height - shape.bodyY : shape.bodyY + shape.bodyH) + height

  readonly property string label: {
    if (!situation) return ""
    const { kind, abbrev, strength } = situation, t = bug.strings.t
    if (kind === "PP" && bug.penaltySeconds >= 0) {
      return t("pp").arg(abbrev).arg(Format.clock(bug.penaltySeconds)).arg(strength)
    }
    if (kind === "PP") return t("ppNoClock").arg(abbrev).arg(strength)
    if (kind === "EN") return t("en").arg(abbrev).arg(strength)
    if (kind === "DP") return strength ? t("dpStrength").arg(abbrev).arg(strength) : t("dp").arg(abbrev)
    return strength
  }
  // Keeps its words on the way out.
  property string lastLabel: ""
  onLabelChanged: if (label) lastLabel = label

  // The team's part of the strip, or as wide as the words.
  readonly property real natural: words.implicitWidth + bug.px(28)
  readonly property real part: !shape || !side ? 0 : side === "home" ? shape.homeW : shape.awayW
  width: !part ? natural : shape.tabGrows ? Math.max(part, Math.min(natural, strip.width)) : part
  height: bug.px(26)

  // One wider than its part grows in toward the middle of the strip.
  readonly property real place: {
    if (!shape) return 0
    if (!side) return Math.round(shape.middle - width / 2)
    const stacked = shape.homeX === shape.awayX
    return side === "away" || stacked ? shape[side + "X"] : Math.max(0, shape.homeX + part - width)
  }
  x: strip.x + place

  property real out: shown ? 1 : 0
  y: !shape ? 0 : bug.low ? shape.bodyY - height * out : shape.bodyY + shape.bodyH - height * (1 - out)
  z: -1
  opacity: shown ? 1 : 0

  readonly property real corner: bug.px(6)
  color: bug.amber
  topLeftRadius: bug.low ? corner : 0; topRightRadius: topLeftRadius
  bottomLeftRadius: bug.low ? 0 : corner; bottomRightRadius: bottomLeftRadius

  Behavior on out { EaseOut { ms: tab.shown ? 200 : 130 } }
  Behavior on x { EaseOut {} }
  Behavior on opacity { NumberAnimation { duration: Style.duration(tab.shown ? 160 : 120) } }

  BugText {
    id: words
    bug: tab.bug
    anchors.centerIn: parent
    text: tab.lastLabel
    color: "#1A1A1A"
    size: 24
    maxWidth: tab.width - tab.bug.px(12)
  }
}
