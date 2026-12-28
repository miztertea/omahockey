.pragma library

// Our own CHANGELOG.md, as [{ version, groups: [{ title, items }, ...] }, ...],
// the newest first and all of it plain text.
function parse(text) {
  const versions = []
  let group = null
  const plain = line => line.replace(/\[([^\]]+)\]\([^)]*\)/g, "$1").replace(/\*\*|`/g, "").trim()
  const open = title => { group = { title, items: [] }; versions[versions.length - 1].groups.push(group) }
  String(text || "").split("\n").forEach(line => {
    const version = /^## (\S+)/.exec(line)?.[1]
    if (version) { versions.push({ version, groups: [] }); group = null }
    else if (!versions.length || !line.trim()) return
    else if (/^\*\*.*\*\*$/.test(line)) open(plain(line))
    else {
      if (!group) open("")
      // A line of its own, or more of the last one.
      if (line.startsWith("- ") || !group.items.length) group.items.push(plain(line.replace(/^- /, "")))
      else group.items.push(group.items.pop() + " " + plain(line))
    }
  })
  return versions
}
