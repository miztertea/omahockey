// Loads one of the plugin's QML JavaScript files into Node, with whatever it
// imports, as an object of everything it declares.
const fs = require("node:fs"), path = require("node:path")

const root = path.join(__dirname, "..")
const loaded = new Map()

// What the files use of Qt, near enough.
const Qt = { locale: name => name.replace("_", "-") }
const modules = { QtQml: { Locale: { ShortFormat: { timeStyle: "short" } } } }

function load(file) {
  const full = path.resolve(root, file)
  if (loaded.has(full)) return loaded.get(full)

  const imports = { Qt }
  const code = fs.readFileSync(full, "utf8")
    .replace(/^\.pragma library$/m, "")
    .replace(/^\.import (\S+) as (\w+)$/gm, (line, from, name) => {
      imports[name] = modules[from] || load(path.join(path.dirname(full), JSON.parse(from)))
      return ""
    })
  const declared = [...code.matchAll(/^(?:function|const|let) (\w+)/gm)].map(match => match[1])
  const exported = new Function(...Object.keys(imports), `${code}\nreturn { ${declared.join(", ")} }`)(
    ...Object.values(imports))
  loaded.set(full, exported)
  return exported
}

// The English catalog, with the bits of Translations and QString it takes.
const catalog = JSON.parse(fs.readFileSync(path.join(root, "i18n/en.json"), "utf8"))
const strings = { t: key => catalog[key] || key }
String.prototype.arg = function (value) {
  const lowest = Math.min(...[...this.matchAll(/%(\d)/g)].map(match => Number(match[1])))
  return this.replaceAll("%" + lowest, String(value))
}

module.exports = { load, strings, catalog, root }
