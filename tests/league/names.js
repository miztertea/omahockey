// Made-up names for everybody: the same person always gets the same one.
const FIRST = `Abel Adri Alvin Anders Ansel Archie Arlo Asher Axel Barrett Beau Benno Bram Brody Bruno Caleb Casper
  Cody Conrad Cyrus Dario Dawson Desmond Devin Dexter Eamon Edgar Eino Elias Ellis Emmett Enzo Felix Finn Fletcher
  Floyd Franz Gideon Grady Gunnar Hank Harlan Hugo Igor Ike Ivan Jarl Jasper Jonah Joss Jules Kai Karl Keaton Klaus
  Lars Leif Lionel Lorne Magnus Marek Marlow Miles Milo Moses Nels Nico Niko Olav Orson Oskar Otis Pavel Pelle Percy
  Quincy Ragnar Ralph Reggie Remy Rex Rolf Roman Rufus Sander Silas Soren Stellan Sven Tariq Tobin Truman Uno Vance
  Viktor Virgil Waldo Wendell Yuri Zane`.split(/\s+/)
const START = `Alder Ash Bar Birch Black Bram Brisk Calder Clar Cold Copper Crow Dal Drum Elk Ember Fair Fen Flint
  Frost Gar Glen Gran Hal Hart Haver Hazel Iron Kess Kil Lark Lind Long Mar Mill Moss Nor Oak Pem Pine Quill
  Raven Red Ros Rust Sand Silver Skar Stone Storm Sum Tam Thorn Tor Under Val Wald Wester Whit Winter
  Wolf Yarrow`.split(/\s+/)
const END = `ansky berg born bridge brook bury dahl den er field ford gard ham holm hurst inen kamp ley low man
  mark mere mont ner nik ov quist rud sen shaw sky son stad stead strom ton vik ward well wick wood
  worth yk`.split(/\s+/)
const LAST = START.flatMap(start => END.map(end => start + end)).filter(name => name.length < 11)

const hash = text => [...String(text)].reduce((n, c) => (Math.imul(n, 31) + c.charCodeAt(0)) >>> 0, 7)
const plain = name => name.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()

const given = { first: new Map(), last: new Map() }, taken = new Set()
// Nobody real is to get a name of somebody else who is.
function avoid(names) { names.forEach(name => taken.add(plain(name))) }

function pick(kind, pool, name) {
  const key = plain(name), known = given[kind]
  if (!known.has(key)) {
    let at = hash(key) % pool.length
    if (kind === "last") while (taken.has(plain(pool[at]))) at = (at + 1) % pool.length
    known.set(key, pool[at])
    if (kind === "last") taken.add(plain(pool[at]))
  }
  return known.get(key)
}
// The one who scores in goal.mp4, by the name on his back.
given.last.set("ehlers", "Varko")
const first = name => name && pick("first", FIRST, name)
const last = name => name && pick("last", LAST, name)

// "S. Jarvis" is to go with "Seth Jarvis", once he's been met.
const initials = new Map(), short = (given, family) => plain(given[0] + " " + family)
function person(given, family) {
  if (/^[A-Z]\./.test(given)) return [initials.get(short(given, family)) ?? first(given)[0] + ".", last(family)]
  initials.set(short(given, family), first(given)[0] + ".")
  return [first(given), last(family)]
}
function full(name) {
  const [given, ...family] = name.trim().split(/\s+/)
  return family.length ? person(given, family.join(" ")).join(" ") : last(given)
}

module.exports = { first, last, person, full, avoid, hash, plain }
