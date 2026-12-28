// The league's cup, 121 by 180, in the few shades of a 16-bit game: a tall banded
// barrel like some cups have, and a square bowl like none.
const { Canvas, rgb } = require("./canvas")

const SILVER = ["#10131f", "#23293c", "#3a4359", "#566179", "#76829a", "#98a4b9", "#bac5d5", "#dbe3ec", "#ffffff"]
  .map(rgb)
const BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const MIDDLE = 60, TILT = 0.17            // seen from a little above

// From the floor up, as [height, how wide at its foot, at its top, what it is].
const PARTS = [
  [3, 36, 36, "edge"], [5, 36, 34, "plain"],
  ...Array(5).fill([[13, 32, 32, "names"], [2, 33, 33, "edge"]]).flat(),
  [4, 32, 25, "plain"], [2, 25, 25, "edge"],
  [6, 23, 23, "names"], [2, 24, 24, "edge"], [6, 20, 20, "names"], [2, 21, 21, "edge"],
  [6, 17, 17, "names"], [2, 18, 18, "edge"], [5, 14, 14, "names"], [2, 15, 15, "edge"],
  [4, 13, 8, "plain"], [4, 7, 7, "plain"], [2, 10, 10, "edge"], [25, 16, 29, "square"], [4, 32, 32, "lip"]
]

// How bright it is around the barrel, from -1 on the left to 1.
const LIGHTS = [[-1, 1], [-0.86, 3], [-0.62, 6.4], [-0.45, 8.6], [-0.28, 6.6], [0.05, 4.4], [0.38, 2.4], [0.62, 3],
  [0.82, 5.2], [0.93, 3.4], [1, 1]]
function light(across) {
  const next = Math.max(1, LIGHTS.findIndex(([at]) => at >= across)), [from, low] = LIGHTS[next - 1]
  const [to, high] = LIGHTS[next]
  return low + (high - low) * (across - from) / (to - from)
}

// The square one shows a corner, with a side in the light and one out of it.
const isSquare = kind => kind === "square" || kind === "lip"
const sides = across => across < 0 ? 6.9 + across * 1.2 : 2.2 + across * 1.4
function depth(half, across, square) {
  return TILT * half * (square ? 1.5 * (1 - Math.abs(across)) : Math.sqrt(1 - across ** 2))
}

function cup() {
  const sheet = new Canvas(121, 180)
  // Between two shades, it's some dots of each.
  const paint = (x, y, bright) => {
    const shade = Math.floor(bright + (BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16)
    sheet.dot(x, y, SILVER[Math.max(0, Math.min(SILVER.length - 1, shade))])
  }
  let floor = 171
  for (const [tall, foot, top, kind] of PARTS) {
    for (let up = 0; up < tall; up++) {
      const half = Math.round(foot + (top - foot) * up / tall), square = isSquare(kind)
      for (let x = -half; x <= half; x++) {
        const across = x / (half + 0.5), bend = depth(half, across, square)
        const front = Math.round(floor - up + bend), back = Math.round(floor - up - bend)
        for (let y = back; y < front; y++) paint(MIDDLE + x, y, 4.6 - across)
        // Names go around in rows, as far as anybody can read them.
        const around = Math.floor(Math.asin(across) * half) + 200, word = Math.floor(around / 3)
        const isName = kind === "names" && up % 3 === 2 && up < tall - 1 && Math.abs(across) < 0.95
          && around % 14 > 1 && (word * 7 + up * 5) % 9 > 2
        const isEdge = kind === "edge" || kind === "lip"
        const groove = isEdge ? up === 0 ? -2.4 : 1.1 : kind === "names" ? -0.5 : 0
        for (const y of [front, front + 1]) {
          paint(MIDDLE + x, y, (square ? sides : light)(across) + groove - (isName ? 2 : 0))
        }
      }
    }
    floor -= tall
  }
  // Down into the bowl: its far sides, the left one in the shade.
  for (let x = -28; x <= 28; x++) {
    const bend = depth(28, x / 28, true)
    for (let y = Math.ceil(floor - bend); y <= floor + bend; y++) {
      paint(MIDDLE + x, y, (x < 0 ? 1.4 : 4) - (y - floor) * 0.12)
    }
  }
  return sheet.png(6)
}

module.exports = { cup }
