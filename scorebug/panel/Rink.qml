import QtQuick

// An NHL rink from above, by the rulebook's measures: 200 feet by 85, with
// (0, 0) at center ice. Each end is tinted with the color of who shoots there.
Canvas {
  id: rink

  property real foot: 3                 // in pixels
  property color leftColor
  property color rightColor
  readonly property real boards: 1.6    // feet around the ice

  function px(x) { return (100 + boards + x) * foot }
  function py(y) { return (42.5 + boards - y) * foot }

  width: (200 + 2 * boards) * foot; height: (85 + 2 * boards) * foot
  onLeftColorChanged: requestPaint()
  onRightColorChanged: requestPaint()
  onFootChanged: requestPaint()

  onPaint: {
    const c = getContext("2d"), red = "#C8102E", blue = "#0B4DA2"
    const line = (x1, y1, x2, y2, wide, color) => {
      c.beginPath(); c.moveTo(x1, y1); c.lineTo(x2, y2)
      c.lineWidth = wide; c.strokeStyle = color; c.stroke()
    }
    const circle = (x, y, r, wide, color) => {
      c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI)
      c.lineWidth = wide; c.strokeStyle = color; c.stroke()
    }
    const dot = (x, y, r, color) => { c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.fillStyle = color; c.fill() }
    const rounded = grow => {
      c.beginPath()
      c.roundedRect(-100 - grow, -42.5 - grow, 200 + 2 * grow, 85 + 2 * grow, 28 + grow, 28 + grow)
    }

    c.reset()
    c.scale(foot, foot)
    c.translate(100 + boards, 42.5 + boards)

    // The boards, with their yellow kick plate.
    rounded(1.5); c.fillStyle = "#FDFDFD"; c.fill()
    rounded(0.5); c.fillStyle = "#F2C230"; c.fill()

    c.save()
    rounded(0); c.clip()
    // Ice, a little brighter down the middle.
    const ice = c.createLinearGradient(0, -42.5, 0, 42.5)
    ice.addColorStop(0, "#DCE8F1"); ice.addColorStop(0.5, "#FAFCFE"); ice.addColorStop(1, "#D6E3ED")
    c.fillStyle = ice; c.fillRect(-100, -42.5, 200, 85)
    const tint = (from, to, color) => {
      const wash = c.createLinearGradient(from, 0, to, 0)
      wash.addColorStop(0, Qt.alpha(color, 0.3)); wash.addColorStop(1, Qt.alpha(color, 0))
      c.fillStyle = wash; c.fillRect(Math.min(from, to), -42.5, 75, 85)
    }
    tint(-100, -25, leftColor)
    tint(100, 25, rightColor)

    // Center ice, and the referee's crease by the scorer's table.
    circle(0, 0, 15, 0.35, blue)
    circle(0, 42.5, 10, 0.35, red)
    line(0, -42.5, 0, 42.5, 1, red)
    for (let y = -41; y < 42; y += 3) line(0, y, 0, y + 1.1, 0.45, "#FFFFFF")
    dot(0, 0, 0.9, blue)

    // The rest is the same at both ends.
    const ends = [-1, 1]
    ends.forEach(end => {
      c.save()
      c.scale(end, 1)
      line(25, -42.5, 25, 42.5, 1, blue)

      // The crease.
      const reach = Math.acos(4.5 / 6)
      c.beginPath()
      c.moveTo(89, -4); c.lineTo(84.5, -4)
      c.arc(89, 0, 6, Math.PI + reach, Math.PI - reach, true)
      c.lineTo(89, 4); c.closePath()
      c.fillStyle = "#8CC8EE"; c.fill()
      c.lineWidth = 0.3; c.strokeStyle = red; c.stroke()

      // The goal line, and behind it the goalie's trapezoid.
      line(89, -42.5, 89, 42.5, 0.35, red)
      line(89, -11, 100, -14, 0.3, red)
      line(89, 11, 100, 14, 0.3, red)

      // The net, a little shadow under it.
      const net = grow => {
        c.beginPath()
        c.moveTo(89, -3 - grow); c.lineTo(91.2 + grow, -3 - grow)
        c.quadraticCurveTo(92.6 + grow, -3 - grow, 92.6 + grow, -1.6)
        c.lineTo(92.6 + grow, 1.6); c.quadraticCurveTo(92.6 + grow, 3 + grow, 91.2 + grow, 3 + grow)
        c.lineTo(89, 3 + grow)
      }
      net(0.7); c.fillStyle = "rgba(20, 40, 60, 0.22)"; c.fill()
      net(0); c.fillStyle = "#FFFFFF"; c.fill()
      c.save(); c.clip()
      for (let at = -8; at < 8; at += 0.8) {
        line(88, at, 94, at + 6, 0.12, "#9AA8B4")
        line(88, at, 94, at - 6, 0.12, "#9AA8B4")
      }
      c.restore()
      net(0); c.lineWidth = 0.45; c.strokeStyle = red; c.stroke()
      line(89, -3.2, 89, 3.2, 0.6, red)

      ends.forEach(wing => {
        const y = 22 * wing
        // Neutral zone.
        dot(20, y, 1, red)
        // The circle, its hash marks, and the corners around the dot.
        circle(69, y, 15, 0.35, red)
        dot(69, y, 1, red)
        ends.forEach(along => {
          ends.forEach(across => {
            line(69 + 2.8 * along, y + 14.8 * across, 69 + 2.8 * along, y + 17 * across, 0.3, red)
            line(69 + 2 * along, y + 0.8 * across, 69 + 6 * along, y + 0.8 * across, 0.3, red)
            line(69 + 2 * along, y + 0.8 * across, 69 + 2 * along, y + 3.8 * across, 0.3, red)
          })
        })
      })
      c.restore()
    })
    c.restore()

    // Where the ice meets the boards.
    rounded(0); c.lineWidth = 0.35; c.strokeStyle = "rgba(40, 60, 80, 0.45)"; c.stroke()
  }
}
