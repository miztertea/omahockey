const test = require("node:test"), assert = require("node:assert/strict")
const { load, catalog } = require("../load")
const Hotkeys = load("lib/Hotkeys.js")
const SHIFT = 0x02000000, CTRL = 0x04000000, ALT = 0x08000000, SUPER = 0x10000000

test("the keys pressed, as Hyprland writes them", () => {
  const { pressed } = Hotkeys
  assert.equal(pressed(0x48, SUPER | SHIFT, 43), "SUPER + SHIFT + H")
  assert.equal(pressed(0x21, SUPER | SHIFT, 10), "SUPER + SHIFT + 1", "an exclamation mark, by its place")
  assert.equal(pressed(0x30, CTRL | ALT, 19), "CTRL + ALT + 0")
  assert.equal(pressed(0x01000042, 0, 197), "F19", "a mouse button set to it, say")
  assert.equal(pressed(0x01000013, SUPER, 111), "SUPER + UP")
  const refused = [[0x43, CTRL], [0x48, SHIFT], [0x48, 0], [0x01000034, 0], [0x3B, SUPER], [0x01000009, SUPER]]
  for (const [key, modifiers] of refused) assert.equal(pressed(key, modifiers, 0), "")
})

test("hotkeys typed by hand", () => {
  const { read } = Hotkeys
  for (const junk of [null, "x", [], { scorebug: 8, nope: "SUPER + H", radio: 'SUPER + H") os.exit(' }]) {
    assert.deepEqual(read(junk), {})
  }
  assert.deepEqual(read({ scorebug: "shift+super + h", radio: "SUPER + SHIFT + H", pin: "CTRL + C" }),
    { scorebug: "SUPER + SHIFT + H" }, "each once")
})

test("what's taken, and taking its place", () => {
  const bind = (modmask, key, description, more) => ({ modmask, key, description, keycode: 0, mouse: false, ...more })
  const taken = Hotkeys.taken([
    bind(65, "M", "Music"), bind(64, "", "Workspace 1", { keycode: 10 }), bind(12, "ALT + CTRL + x", ""),
    bind(65, "H", "OmaHockey: Radio"), bind(64, "mouse:272", "Move", { mouse: true })
  ])
  assert.deepEqual(taken, { "SUPER + SHIFT + M": "Music", "SUPER + 1": "Workspace 1", "CTRL + ALT + X": "" })

  const lua = hotkeys => Hotkeys.bindAll(hotkeys, taken, () => 'a "name"')
  const last = '), { description = "OmaHockey: a \\"name\\"" })'
  assert.equal(lua({}), "")
  assert.equal(lua({ menu: "SUPER + H" }), 'hl.bind("SUPER + H", hl.dsp.global("omahockey:menu"' + last)
  assert.equal(lua({ pin: "SUPER + 1" }).split(" end ")[1],
    'hl.bind("SUPER + code:10", hl.dsp.global("omahockey:pin"' + last, "a digit by its place")

  const { spellings } = Hotkeys
  assert.deepEqual(spellings("F19"), ["F19"])
  assert.deepEqual(spellings("CTRL + 0"), ["CTRL + 0", "CONTROL + 0", "CTRL + code:19", "CONTROL + code:19"])
  assert.ok(spellings("SUPER + SHIFT + G").includes("SHIFT + MOD4 + G"), "in any order, by any name")
  assert.ok(spellings("SUPER + SHIFT + M").every(keys => lua({ radio: "SUPER + SHIFT + M" }).includes(`"${keys}"`)))
})

test("every one has a name", () => {
  for (const action of Hotkeys.ACTIONS) assert.ok(catalog["hotkey." + action], action)
  assert.equal(Hotkeys.label("CTRL + ALT + F5"), "Ctrl + Alt + F5")
})
