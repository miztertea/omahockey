.pragma library

// How the broadcast graphics are painted on a Canvas.

// From x1 to x2 along the middle, with ends that lean by that much either way,
// or are straight.
function slab(c, height, lean, { from, to, straightFrom = false, straightTo = false, fill }) {
  const start = straightFrom ? 0 : lean, end = straightTo ? 0 : lean
  c.beginPath()
  c.moveTo(from + start, 0); c.lineTo(to + end, 0)
  c.lineTo(to - end, height); c.lineTo(from - start, height)
  c.closePath()
  c.fillStyle = fill
  c.fill()
}

// A team's color, darker at the outside.
function shaded(c, height, outside, inside, color) {
  const sheen = c.createLinearGradient(outside, 0, inside, height)
  sheen.addColorStop(0, Qt.darker(color, 1.7)); sheen.addColorStop(1, Qt.lighter(color, 1.12))
  return sheen
}

// A team's banner: its color with light on it, and a dark end as wide as stage with
// a stripe along it.
function banner(c, width, height, { radius, lean, stage, stripe, unit, primary, trim }) {
  c.reset()
  c.beginPath(); c.roundedRect(0, 0, width, height, radius, radius); c.clip()
  slab(c, height, lean, {
    from: 0, to: width, straightFrom: true, straightTo: true, fill: shaded(c, height, width, 0, primary)
  })
  beams(c, height, lean, [0.5, 0.62, 0.76].map(share => width * share), unit)
  slab(c, height, lean, { from: 0, to: stage, straightFrom: true, fill: "rgba(0, 0, 0, 0.28)" })
  slab(c, height, lean, { from: stage, to: stage + stripe, fill: trim })
}

// Light through the rafters: three beams, each wider than the last.
function beams(c, height, lean, xs, unit) {
  xs.forEach((x, i) => slab(c, height, lean, {
    from: x, to: x + (14 + 8 * (i % 3)) * unit, fill: "rgba(255, 255, 255, 0.045)"
  }))
}
