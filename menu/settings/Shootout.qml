import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../../lib"
import "../controls"

// Just for fun: aim, click, and beat the goalie, who gets quicker with every goal
// in a row. Nothing moves until somebody's here.
Item {
  id: rink

  required property var strings
  required property color jersey        // the goalie's
  property int shots: 0
  property int goals: 0
  property int streak: 0
  property string call: ""              // goal, hatTrick, save, post or wide
  readonly property bool scored: call === "goal" || call === "hatTrick"

  readonly property real pixel: Style.space(3)
  readonly property real goalLine: width - Style.space(90)
  readonly property real nearPost: Style.space(24)      // the net, from above
  readonly property real farPost: height - Style.space(20)
  property real aim: height / 2

  // What becomes of a puck that gets there at this height.
  function judge(y) {
    const reach = puck.height / 2
    if (Math.abs(y - nearPost) <= reach || Math.abs(y - farPost) <= reach) return "post"
    if (y < nearPost || y > farPost) return "wide"
    if (Math.abs(y - goalie.y - goalie.height / 2) < goalie.height / 2 + reach) return "save"
    return streak % 3 === 2 ? "hatTrick" : "goal"
  }
  function shoot() {
    if (flight.running || call) return
    shots++
    flight.to = Qt.point(goalLine, aim)
    flight.restart()
  }
  function arrive() {
    call = judge(flight.to.y)
    if (scored) { goals++; streak++ } else streak = 0
    if (call === "hatTrick") hats.restart()
    faceoff.restart()
  }
  Timer {
    id: faceoff
    interval: rink.call === "hatTrick" ? 2200 : 1100
    onTriggered: { rink.call = ""; puck.spot = puck.home }
  }

  height: Style.space(150)
  clip: true
  activeFocusOnTab: true
  Keys.onSpacePressed: shoot()
  Keys.onUpPressed: aim = Math.max(0, aim - Style.space(12))
  Keys.onDownPressed: aim = Math.min(height, aim + Style.space(12))

  // The ice, with the blue line, the goal line and the crease.
  Rectangle { anchors.fill: parent; color: "#dfeef7" }
  Rectangle { x: parent.width * 0.2; width: 2 * rink.pixel; height: parent.height; color: "#4a7fc4" }
  Rectangle {
    x: rink.goalLine - width / 2; y: rink.nearPost - rink.pixel * 2
    width: Style.space(76); height: rink.farPost - rink.nearPost + rink.pixel * 4
    radius: width / 2
    color: "#a9d4f0"
    border { width: rink.pixel; color: "#d0424a" }
  }
  Rectangle { x: rink.goalLine; width: Style.space(90); height: parent.height; color: "#dfeef7" }
  Rectangle { x: rink.goalLine; width: rink.pixel; height: parent.height; color: "#d0424a" }

  // The net.
  Rectangle {
    id: net
    x: rink.goalLine; y: rink.nearPost
    width: Style.space(33); height: rink.farPost - rink.nearPost
    color: rink.scored ? "#ffc9c9" : "#f6fafc"
    border { width: rink.pixel; color: "#d0424a" }
    Repeater {
      model: 4
      Rectangle {
        required property int index
        x: (index + 1) * net.width / 5
        width: 1; height: net.height
        color: "#a8b4bc"
      }
    }
    Repeater {
      model: 10
      Rectangle {
        required property int index
        y: (index + 1) * net.height / 11
        width: net.width; height: 1
        color: "#a8b4bc"
      }
    }
  }
  // The lamp behind it.
  Rectangle {
    anchors.centerIn: lamp
    visible: rink.scored
    width: Style.space(90); height: width; radius: width / 2
    color: "#ff3030"
    SequentialAnimation on opacity {
      running: rink.scored && Style.duration(100) > 0
      loops: Animation.Infinite
      NumberAnimation { from: 0.5; to: 0.1; duration: 220 }
      NumberAnimation { from: 0.1; to: 0.5; duration: 220 }
    }
  }
  PixelArt {
    id: lamp
    x: rink.goalLine + Style.space(50)
    anchors.verticalCenter: parent.verticalCenter
    pixel: rink.pixel
    rows: ["..rrr..", ".rwrrr.", ".rwrrr.", ".rrrrr.", ".rrrrr.", "ggggggg", "ggggggg"]
    colors: ({ r: rink.scored ? "#ff2020" : "#7d2a2e", w: rink.scored ? "#ffffff" : "#a85a5e", g: "#4b5560" })
  }

  PixelArt {
    id: goalie
    readonly property real low: rink.farPost - height - rink.pixel
    readonly property real high: rink.nearPost + rink.pixel
    x: rink.goalLine - width - rink.pixel
    y: (high + low) / 2
    pixel: rink.pixel
    rows: ["..hhhh..", "..hmmh..", "..hmmh..", ".jjjjjj.", "bjjjjjjg", "bjjjjjjg", "b.jjjj.g", "b.pppp..",
      "bbpp.pp.", ".ppp.ppp"]
    colors: ({ h: "#26303a", m: "#c9d3da", j: rink.jersey, b: "#c89b62", g: "#7a5a3a", p: "#ffffff" })
    SequentialAnimation on y {
      running: (mouse.containsMouse || rink.activeFocus) && !rink.call && Style.duration(100) > 0
      loops: Animation.Infinite
      NumberAnimation { to: goalie.low; duration: goalie.pace; easing.type: Easing.InOutSine }
      NumberAnimation { to: goalie.high; duration: goalie.pace; easing.type: Easing.InOutSine }
    }
    readonly property int pace: Math.max(320, 900 - 90 * rink.streak)
  }

  // Where it would go.
  Repeater {
    model: mouse.containsMouse || rink.activeFocus ? 9 : 0
    Rectangle {
      required property int index
      readonly property real part: (index + 1) / 10
      visible: !flight.running && !rink.call
      x: puck.home.x + (rink.goalLine - puck.home.x) * part - width / 2
      y: puck.home.y + (rink.aim - puck.home.y) * part - height / 2
      width: rink.pixel; height: width
      color: "#26303a"
      opacity: 0.35
    }
  }
  PixelArt {
    id: puck
    readonly property point home: Qt.point(Style.space(60), rink.height / 2)
    property point spot: home           // its middle
    x: spot.x - width / 2; y: spot.y - height / 2
    pixel: rink.pixel
    rows: [".kkkk.", "kddddk", "kkkkkk", ".kkkk."]
    colors: ({ k: "#14181c", d: "#3a434c" })
    PropertyAnimation {
      id: flight
      target: puck; property: "spot"
      duration: Style.duration(260)
      onFinished: rink.arrive()
    }
  }

  // For three in a row.
  Item {
    id: thrown
    property real fall: 0
    anchors.fill: parent
    visible: rink.call === "hatTrick"
    NumberAnimation { id: hats; target: thrown; property: "fall"; from: 0; to: 1; duration: Style.duration(1400) }
    Repeater {
      model: 14
      PixelArt {
        required property int index
        // Here and there, but the same every time.
        readonly property real late: (index * 5 % 14) / 14 * 0.5
        x: (index + 0.5) / 14 * (rink.goalLine - width)
        y: Math.min(1, Math.max(0, (thrown.fall - late) * 2)) * (rink.height * (0.55 + (index * 3 % 7) / 18)) - height
        pixel: Style.space(2)
        rows: ["..cccc..", ".cccccc.", ".cccccc.", "bbbbbbbb"]
        colors: ({ c: index % 3 ? "#26303a" : String(rink.jersey), b: "#14181c" })
      }
    }
  }

  Label {
    x: Style.space(14); y: Style.space(10)
    text: rink.shots ? rink.strings.t("shootout.score").arg(Commons.I18n.formatNumber(rink.goals))
      .arg(Commons.I18n.formatNumber(rink.shots)) : rink.strings.t("shootout.start")
    color: "#26303a"
    font.bold: true
  }
  Label {
    visible: rink.call !== ""
    x: (rink.goalLine - width) / 2
    anchors.verticalCenter: parent.verticalCenter
    text: rink.call ? rink.strings.t("shootout." + rink.call) : ""
    color: rink.scored ? "#c8202a" : "#26303a"
    font { pixelSize: Style.space(34); bold: true }
  }
  ClickArea {
    id: mouse
    cursorShape: Qt.CrossCursor
    onPositionChanged: event => rink.aim = event.y
    onPressed: event => { rink.aim = event.y; rink.shoot() }
  }
}
