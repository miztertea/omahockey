// A small picture to draw on, pixel by pixel, and a PNG of it.
const zlib = require("node:zlib")

const rgb = hex => [1, 3, 5].map(at => parseInt(hex.slice(at, at + 2), 16))
const mix = (a, b, share) => a.map((value, i) => value + (b[i] - value) * share)

class Canvas {
  constructor(width, height) {
    Object.assign(this, { width, height, data: Buffer.alloc(width * height * 4) })
  }
  dot(x, y, color) {
    x = Math.round(x); y = Math.round(y)
    if (x < 0 || y < 0 || x >= this.width || y >= this.height) return
    const at = (y * this.width + x) * 4, { data } = this
    for (let i = 0; i < 3; i++) data[at + i] = color[i]
    data[at + 3] = 255
  }
  // color, or one for each place in it, or null for none there.
  oval(x, y, across, down, color) {
    for (let j = Math.floor(y - down); j <= y + down; j++) {
      for (let i = Math.floor(x - across); i <= x + across; i++) {
        if (((i - x) / across) ** 2 + ((j - y) / down) ** 2 > 1.04) continue
        const here = typeof color === "function" ? color(i, j) : color
        if (here) this.dot(i, j, here)
      }
    }
  }
  png(scale = 1) {
    const { width, height, data } = this, stride = width * scale * 4 + 1, rows = Buffer.alloc(stride * height * scale)
    for (let y = 0; y < height * scale; y++) {
      for (let x = 0; x < width * scale; x++) {
        const from = (Math.floor(y / scale) * width + Math.floor(x / scale)) * 4
        data.copy(rows, y * stride + 1 + x * 4, from, from + 4)
      }
    }
    const chunk = (name, body) => {
      const size = Buffer.alloc(4), sum = Buffer.alloc(4), named = Buffer.concat([Buffer.from(name), body])
      size.writeUInt32BE(body.length); sum.writeUInt32BE(zlib.crc32(named))
      return Buffer.concat([size, named, sum])
    }
    const head = Buffer.alloc(13)
    head.writeUInt32BE(width * scale, 0); head.writeUInt32BE(height * scale, 4); head.set([8, 6, 0, 0, 0], 8)
    return Buffer.concat([Buffer.from("89504e470d0a1a0a", "hex"), chunk("IHDR", head),
      chunk("IDAT", zlib.deflateSync(rows)), chunk("IEND", Buffer.alloc(0))])
  }
}

module.exports = { Canvas, rgb, mix }
