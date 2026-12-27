.pragma library

// Hotkeys, as Hyprland writes them: "SUPER + SHIFT + H".

// What can have one, in the order they're offered.
const ACTIONS = ["scorebug", "panel", "pin", "radio", "games", "menu"]

// In the order they're written, with Hyprland's bit for each, Qt's, and what else
// Hyprland calls it.
const MODIFIERS = [
  { name: "SUPER", bit: 64, qt: 0x10000000, also: ["WIN", "LOGO", "MOD4", "META"] },
  { name: "CTRL", bit: 4, qt: 0x04000000, also: ["CONTROL"] },
  { name: "ALT", bit: 8, qt: 0x08000000, also: ["MOD1"] },
  { name: "SHIFT", bit: 1, qt: 0x02000000, also: [] }
]
// Qt's numbers for the keys that aren't a letter, a digit or an F key.
const NAMED = {
  0x20: "SPACE", 0x01000004: "RETURN", 0x01000006: "INSERT", 0x01000010: "HOME", 0x01000011: "END",
  0x01000012: "LEFT", 0x01000013: "UP", 0x01000014: "RIGHT", 0x01000015: "DOWN"
}
const FIRST_F = 0x01000030
const KEY = new RegExp(`^([A-Z0-9]|F([1-9]|1\\d|2[0-4])|${Object.values(NAMED).join("|")})$`)

// Digits go by their place, as Shift and some keyboards make something else of
// them: keycode 10 is 1, and 19 is 0.
const digitAt = keycode => keycode >= 10 && keycode <= 19 ? String((keycode - 9) % 10) : ""

// By itself, still on the way to a hotkey: Shift, Ctrl, Super, Alt and the like.
const isModifier = key => (key >= 0x01000020 && key <= 0x01000023) || key === 0x01001103
  || key === 0x01000053 || key === 0x01000054

const write = (key, has) => MODIFIERS.filter(has).map(({ name }) => name).concat(key).join(" + ")

// The key pressed, or "" for one that can't be used.
function pressed(key, modifiers, keycode) {
  const name = digitAt(keycode) || (key >= 0x41 && key <= 0x5A ? String.fromCharCode(key)
    : key >= FIRST_F && key < FIRST_F + 24 ? "F" + (key - FIRST_F + 1) : NAMED[key] ?? "")
  return name && clean(write(name, ({ qt }) => modifiers & qt))
}

// One that leaves typing and the apps' own shortcuts alone: with Super, with
// both Ctrl and Alt, or on an F key that few keyboards have. Otherwise "".
function clean(value) {
  if (typeof value !== "string") return ""
  const names = value.toUpperCase().split("+").map(name => name.trim()), key = names.pop()
  if (!KEY.test(key) || !names.every(name => MODIFIERS.some(modifier => modifier.name === name))) return ""
  const special = names.includes("SUPER") || (names.includes("CTRL") && names.includes("ALT"))
  return special || /^F(1[3-9]|2\d)$/.test(key) ? write(key, ({ name }) => names.includes(name)) : ""
}

// By action, each hotkey once.
function read(value) {
  const raw = value && typeof value === "object" ? value : {}, kept = {}
  ACTIONS.forEach(action => {
    const keys = clean(raw[action])
    if (keys && !Object.values(kept).includes(keys)) kept[action] = keys
  })
  return kept
}

// Ours go by this in Hyprland's own list.
const OURS = "OmaHockey: "
const isOurs = ({ description }) => String(description).startsWith(OURS)

// What Hyprland has on each, going by `hyprctl -j binds`.
function taken(binds) {
  const others = {}
  binds.filter(bind => !bind.mouse && !isOurs(bind)).forEach(({ key, keycode, modmask, description }) => {
    const name = digitAt(keycode) || String(key).split("+").pop().trim().toUpperCase()
    if (name) others[write(name, ({ bit }) => modmask & bit)] = String(description || "")
  })
  return others
}

const placeOf = digit => `code:${(Number(digit) || 10) + 9}`

// Every way to write one. Hyprland takes a hotkey out only as it was written in
// the config, but for the case and spaces.
function spellings(keys) {
  const names = keys.split(" + "), key = names.pop()
  const orders = left => left.length ? left.reduce((all, name) => {
    const { also } = MODIFIERS.find(modifier => modifier.name === name)
    const rest = orders(left.filter(other => other !== name))
    return all.concat(...[name, ...also].map(first => rest.map(next => [first, ...next])))
  }, []) : [[]]
  const ends = /^\d$/.test(key) ? [key, placeOf(key)] : [key]
  return [].concat(...ends.map(end => orders(names).map(order => order.concat(end).join(" + "))))
}

// For Hyprland to run: ours, each in place of what had its keys.
function bindAll(hotkeys, others, nameOf) {
  return Object.keys(hotkeys).map(action => {
    const keys = hotkeys[action]
    const clear = keys in others
      ? `for _, keys in ipairs({ "${spellings(keys).join('", "')}" }) do hl.unbind(keys) end ` : ""
    return `${clear}hl.bind("${keys.replace(/\b\d$/, placeOf)}", hl.dsp.global("omahockey:${action}"), `
      + `{ description = ${JSON.stringify(OURS + nameOf(action))} })`
  }).join(" ")
}

// As it's shown: "Super", "Shift", "H".
function names(keys) { return keys.split(" + ").map(name => name[0] + name.slice(1).toLowerCase()) }
function label(keys) { return names(keys).join(" + ") }
