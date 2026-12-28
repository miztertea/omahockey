import QtQuick

// A little pixel art: a letter for each pixel, and a color for each letter.
Canvas {
  id: art

  required property var rows
  required property var colors
  required property real pixel

  width: rows[0].length * pixel; height: rows.length * pixel
  onColorsChanged: requestPaint()
  onPaint: {
    const c = getContext("2d")
    c.reset()
    rows.forEach((row, y) => row.split("").forEach((letter, x) => {
      if (!colors[letter]) return
      c.fillStyle = colors[letter]
      c.fillRect(x * pixel, y * pixel, pixel, pixel)
    }))
  }
}
