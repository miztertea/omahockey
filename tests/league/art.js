// The league's logos and its players' portraits.
const { Canvas, rgb, mix } = require("./canvas")
const { hash } = require("./names")
// From Material Design Icons, by Pictogrammers: Apache 2.0.
const EMBLEMS = require("./emblems.json")

const CRESTS = {
  round: "M50 3a47 47 0 1 0 0 94a47 47 0 1 0 0-94z",
  shield: "M50 3 92 14v36c0 24-18 39-42 47C26 89 8 74 8 50V14z",
  hexagon: "M50 2 92 26v48L50 98 8 74V26z"
}

function logo({ abbrev, primary, accent, emblem }) {
  const shapes = Object.keys(CRESTS), shape = shapes[hash(abbrev + "crest") % shapes.length]
  const size = 2.6, corner = 50 - 12 * size
  const trim = accent === primary ? "#ffffff" : accent
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="-20 -5 140 110">
<path d="${CRESTS[shape]}" fill="${primary}" stroke="#ffffff" stroke-width="9" stroke-linejoin="round"/>
<path d="${CRESTS[shape]}" fill="${primary}" stroke="${trim}" stroke-width="4" stroke-linejoin="round"/>
<path d="${EMBLEMS[emblem]}" transform="translate(${corner} ${corner}) scale(${size})" fill="#ffffff"/>
</svg>
`
}

const SKIN = ["#f3cfb0", "#eec09a", "#e2ab80", "#c68a5e", "#9a6440", "#6f4429"].map(rgb)
const HAIR = ["#2a1c14", "#4a2f1c", "#6e4526", "#a8743a", "#d6ac5c", "#15120f", "#8c3f1d"].map(rgb)
const EYES = ["#3b2a1a", "#3f6b8c", "#4d6b3f", "#2b2b2b"].map(rgb)
const DARK = [24, 20, 24]

// 40 by 40, in the team's colors. seed is the player's number with the league.
function portrait(seed, { primary, accent }) {
  const sheet = new Canvas(40, 40), roll = (what, sides) => hash(what + seed) % sides
  const tone = roll("skin", 8) % 6, skin = SKIN[tone]
  const hair = HAIR[tone > 2 ? [0, 1, 5][roll("hair", 3)] : roll("hair", 7)]
  const shade = mix(skin, DARK, 0.22)
  const shirt = rgb(primary), trim = rgb(accent === primary ? "#ffffff" : accent)
  const wide = 8 + roll("wide", 2), style = roll("style", 6), beard = roll("beard", 5)

  sheet.oval(20, 44, 17, 13, (x, y) => mix(shirt, DARK, x > 27 ? 0.25 : 0))
  sheet.oval(20, 32.5, 7, 4, trim)
  sheet.oval(20, 29.5, 4.6, 5.5, shade)
  if (style === 5) sheet.oval(20, 19, wide + 2.4, 11.5, mix(hair, DARK, 0.25))
  for (const side of [-1, 1]) sheet.oval(20 + side * wide, 20, 1.6, 2.4, shade)
  sheet.oval(20, 19, wide, 10.5, x => x > 20 + wide * 0.55 ? shade : skin)

  const jaw = mix(hair, skin, beard === 1 ? 0.62 : 0.12)
  if (beard === 1 || beard === 2) {
    sheet.oval(20, 19, wide, 10.5, (x, y) => y > 22 && (y > 24 || Math.abs(x - 20) > 5) && jaw)
  }
  if (beard === 3) sheet.oval(20, 24, 4, 1.2, jaw)

  // Hair: short, swept, tall, curly, a bald one's stubble, long.
  const line = [13, 12, 13, 13, 9, 13][style]
  const top = style === 4 ? mix(hair, skin, 0.7) : hair
  sheet.oval(20, 18, wide + 0.6, 11, (x, y) => {
    const edge = line + (style === 1 ? (x - 20) * 0.28 : 0) - (Math.abs(x - 20) > wide - 2 ? -4 : 0)
    return y < edge && (x > 22 ? mix(top, DARK, 0.18) : top)
  })
  if (style === 2) sheet.oval(19, 8, wide - 1, 4, hair)
  if (style === 3) {
    const locks = [hair, mix(hair, DARK, 0.2)]
    for (let i = -4; i <= 4; i++) sheet.oval(20 + i * 2.2, 8 + i * i * 0.35, 2.4, 2.4, locks[Math.abs(i % 2)])
  }

  for (const side of [-1, 1]) {
    const x = 20 + side * 4
    for (let i = -1; i <= 1; i++) sheet.dot(x + i, 16 + (roll("brow", 2) && i === side ? 1 : 0), mix(hair, DARK, 0.3))
    sheet.dot(x - 1, 18, [250, 250, 250]); sheet.dot(x + 1, 18, [250, 250, 250])
    sheet.dot(x, 18, EYES[roll("eyes", 4)]); sheet.dot(x, 19, mix(skin, DARK, 0.12))
  }
  for (let y = 18; y < 22; y++) sheet.dot(21, y, shade)
  sheet.dot(20, 22, shade); sheet.dot(19, 22, shade)
  const smile = roll("smile", 3)
  for (let x = 17; x <= 23; x++) {
    sheet.dot(x, 25 - (smile && (x === 17 || x === 23) ? 1 : 0), mix(skin, [120, 30, 30], 0.6))
  }
  if (smile === 2) for (let x = 18; x <= 22; x++) sheet.dot(x, 25, [250, 250, 250])
  return sheet.png(6)
}

module.exports = { logo, portrait }
