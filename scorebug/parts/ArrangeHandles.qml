import QtQuick

// Laid over the strip to move and resize it: a drag moves it, a drag on either
// end resizes it about its middle, and a click is "done". Only in a mode of its
// own, so the ends never get in the way of a click. (Not with Super held:
// Hyprland gives that drag to the window underneath.)
Item {
  id: handles

  required property var bug
  readonly property real corner: bug.px(8)

  // Where the pointer is in something that stays put while the strip moves.
  function pointer(area, mouse) { return area.mapToItem(bug.parent, mouse.x, mouse.y) }

  MouseArea {
    id: body
    property point from
    property bool dragged: false
    anchors.fill: parent
    preventStealing: true
    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    onPressed: mouse => { dragged = false; from = handles.pointer(body, mouse) }
    onPositionChanged: mouse => {
      if (!pressed) return
      const at = handles.pointer(body, mouse), dx = at.x - from.x, dy = at.y - from.y
      if (!dragged) {
        if (Math.abs(dx) + Math.abs(dy) < 6) return
        dragged = true
        handles.bug.moveStarted()
      }
      handles.bug.moved(dx, dy)
    }
    onReleased: if (dragged) handles.bug.moveEnded(); else handles.bug.arrangeToggled()
    onCanceled: if (dragged) handles.bug.moveEnded()
  }

  Rectangle {
    anchors.fill: parent
    radius: handles.corner
    color: "transparent"
    border.color: handles.bug.gold
    border.width: Math.max(1, handles.bug.px(2))
  }

  Grip { id: leftGrip; anchors.left: parent.left }
  Grip { id: rightGrip; anchors.right: parent.right; atRight: true }

  component Grip: MouseArea {
    id: grip
    property bool atRight: false
    property real middle: 0             // of the strip as it was, which stays put
    property real from: 0
    function distance(mouse) { return Math.abs(handles.pointer(grip, mouse).x - middle) }

    width: handles.bug.px(44); height: parent.height
    preventStealing: true
    cursorShape: Qt.SizeHorCursor
    onPressed: mouse => {
      middle = handles.mapToItem(handles.bug.parent, handles.width / 2, 0).x
      from = Math.max(1, distance(mouse))
      handles.bug.resizeStarted()
    }
    onPositionChanged: mouse => { if (pressed) handles.bug.resized(distance(mouse) / from) }
    onReleased: handles.bug.resizeEnded()
    onCanceled: handles.bug.resizeEnded()

    Rectangle {
      x: grip.atRight ? parent.width - width : 0
      width: handles.bug.px(16); height: parent.height
      color: handles.bug.gold
      topLeftRadius: grip.atRight ? 0 : handles.corner; bottomLeftRadius: topLeftRadius
      topRightRadius: grip.atRight ? handles.corner : 0; bottomRightRadius: topRightRadius
      Row {
        anchors.centerIn: parent
        spacing: handles.bug.px(3)
        Repeater {
          model: 2
          delegate: Rectangle {
            width: Math.max(1, handles.bug.px(2)); height: handles.bug.px(18)
            color: handles.bug.ink
            opacity: 0.6
          }
        }
      }
    }
  }

  Rectangle {
    readonly property real gap: handles.bug.px(4)
    x: handles.bug.centeredX(width) - handles.bug.stripItem.x
    y: handles.bug.low ? -height - gap : handles.height + gap
    width: hint.width + handles.bug.px(20); height: handles.bug.px(24)
    radius: handles.bug.px(6)
    color: handles.bug.gold
    BugText {
      id: hint
      bug: handles.bug
      anchors.centerIn: parent
      text: handles.bug.strings.t("arrangeHint")
      color: handles.bug.ink
      size: 19
    }
  }
}
