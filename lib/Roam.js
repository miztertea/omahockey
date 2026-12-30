.pragma library

// The arrow a key stands for, with h, j, k and l as in Omarchy's own panels, or the key
// itself.
function arrow({ key }) {
  return { [Qt.Key_H]: Qt.Key_Left, [Qt.Key_J]: Qt.Key_Down, [Qt.Key_K]: Qt.Key_Up, [Qt.Key_L]: Qt.Key_Right }[key]
    ?? key
}

// The arrow keys, among all in here that Tab gets to in turn. false if there's
// nothing that way.
function go(area, way) {
  const stops = [], boxOf = item => item.mapToItem(area, 0, 0, item.width, item.height)
  let item = area.nextItemInFocusChain()
  while (item && !stops.includes(item)) { stops.push(item); item = item.nextItemInFocusChain() }
  const from = stops.find(stop => stop.activeFocus)
  const next = from ? stops[nearest(boxOf(from), stops.map(boxOf), way)] : stops[0]
  if (next) next.forceActiveFocus()
  return !!next
}

// Which of these boxes an arrow key goes to from this one, by index, or -1: the
// nearest that way, and rather one straight ahead than one off to the side.
// way is [-1, 0] for left, [0, 1] for down.
function nearest(from, boxes, [right, down]) {
  const far = box => {
    // A button in a row is that way from the row if it's in that half.
    if (holds(from, box) || holds(box, from)) {
      return (middle(box, down) - middle(from, down)) * (right || down) > 1 ? 0 : Infinity
    }
    const x = apart(from.x, from.width, box.x, box.width), y = apart(from.y, from.height, box.y, box.height)
    const ahead = right ? x * right : y * down, aside = Math.abs(right ? y : x)
    return ahead > 0 ? ahead + 4 * aside + Math.abs(middle(from, right) - middle(box, right)) / 100 : Infinity
  }
  const all = boxes.map(far), least = Math.min(...all)
  return least < Infinity ? all.indexOf(least) : -1
}

// From one stretch to another: 0 if they overlap, and less if it's before. Touching
// is 1, give or take a pixel.
function apart(a, long, b, wide) {
  const after = b - (a + long), before = a - (b + wide)
  return after > -1 ? Math.max(0, after) + 1 : before > -1 ? -Math.max(0, before) - 1 : 0
}
function holds(one, other) {
  return one.x <= other.x && one.y <= other.y && one.x + one.width >= other.x + other.width
    && one.y + one.height >= other.y + other.height
}
function middle(box, across) { return across ? box.y + box.height / 2 : box.x + box.width / 2 }
