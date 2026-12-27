.pragma library
.import "Clean.js" as Clean
.import "Teams.js" as Teams

// How both teams are expected to line up, from the story the league's writers
// keep up to date all season, with a section for every game:
//
//   ## **PENGUINS (15-19-3) at HURRICANES (27-6-3)**
//   **Penguins projected lineup**
//   Tommy Novak -- Sidney Crosby -- Bryan Rust
//   ***Scratched:** Chase Pietila*
//
// A team: { forwards, defense, goalies, scratched, injured }, with the first
// two as lines of players, { player, first, who, number, photo }. A name that
// isn't on the roster has only that.

const STORY = "nhl-lineup-projections-"

// Its address for a game: 2026020589 is from the season of 2026-27.
function storyFor(id) {
  const year = Number(id.slice(0, 4))
  return `${STORY}${year}-${String((year + 1) % 100).padStart(2, "0")}-season`
}

const plain = name => name.normalize("NFD").replace(/[^A-Za-z]/g, "").toLowerCase()

// roster/<team>/current, by name.
function rosterOf(text) {
  const players = {}
  readRoster(text).forEach(player => { players[plain(player.first + player.who)] = player })
  return players
}

function readRoster(text) {
  const data = Clean.parseJson(text) || {}
  return [data.forwards, data.defensemen, data.goalies]
    .reduce((all, group) => all.concat(Clean.list(group, 60)), [])
    .map(p => ({
      player: Clean.id(p?.id), first: Clean.name(p?.firstName), who: Clean.name(p?.lastName),
      number: String(Clean.integer(p?.sweaterNumber, 99) || ""), photo: Clean.photo(p?.headshot),
      position: Clean.matching(p?.positionCode, /^[CLRDG]$/)
    }))
    .filter(p => p.player && p.who)
}

// { away, home }, or null when the story doesn't have the game.
function parse(story, teams, rosters) {
  const parts = Clean.list(Clean.parseJson(story)?.parts, 200).filter(part => part?.type === "markdown")
  const sections = parts.map(part => String(part.content || "").slice(0, 20000)).join("\n").split(/^## /m)
  for (const section of sections) {
    const lines = section.split("\n").map(line => Clean.text(line.replace(/\[([^\]]*)\]\([^)]*\)/g, "$1"), 1000))
    const away = lineup(lines, teams.away.abbrev, rosterOf(rosters.away))
    const home = lineup(lines, teams.home.abbrev, rosterOf(rosters.home))
    if (away && home) return { away, home }
  }
  return null
}

function lineup(lines, abbrev, roster) {
  const title = /^\*\*(.+) projected lineup\*\*$/, name = Teams.find(abbrev)?.name ?? ""
  const start = lines.findIndex(line => title.test(line) && name.endsWith(title.exec(line)[1]))
  if (start < 0) return null
  const team = { forwards: [], defense: [], goalies: [], scratched: "", injured: "" }
  for (const line of lines.slice(start + 1)) {
    const note = /^\*+(Scratched|Injured):\*+ *(.*?)\*?$/.exec(line)
    if (note) team[note[1].toLowerCase()] = note[2] === "None" ? "" : note[2]
    else if (line.startsWith("*")) break
    else if (line) {
      const players = line.split(/ *(?:--|–|—) */).slice(0, 3).map(full => find(roster, full))
      if (players.length === 1) team.goalies.push(players[0])
      else team[players.length === 3 ? "forwards" : "defense"].push(players)
    }
  }
  const most = { forwards: 5, defense: 4, goalies: 3 }
  Object.keys(most).forEach(group => { team[group] = team[group].slice(0, most[group]) })
  return team.forwards.length ? team : null
}

function find(roster, full) {
  const [first, ...rest] = Clean.name(full).split(" ")
  return roster[plain(full)] ?? { player: "", first, who: rest.join(" ") || first, number: "", photo: "" }
}
