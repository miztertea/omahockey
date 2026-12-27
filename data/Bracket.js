.pragma library

// How a bracket of any shape hangs together, and what it was after each game.
// The formats changed a dozen times, so nothing here counts on one: a series
// follows from another if the winner of that one is in it.

// Which earlier series each side comes from, by letter: { O: ["N", "M"], A: ["", ""], ... }.
function feeders(series) {
  const from = {}
  series.forEach(({ letter, round, sides }) => {
    from[letter] = sides.map(({ team }) => series.filter(other => other.round < round && other.won >= 0
      && other.sides[other.won].team.abbrev === team.abbrev).sort((a, b) => b.round - a.round)[0]?.letter ?? "")
  })
  return from
}

// Every game of a spring in the order they were played: [{ letter, round, number, game }].
function inOrder({ series }) {
  const all = series.reduce((games, { letter, round, games: own }) =>
    games.concat(own.map((game, i) => ({ letter, round, number: i + 1, game }))), [])
  return all.sort((a, b) => a.game.day < b.game.day ? -1 : a.game.day > b.game.day ? 1 : a.game.id < b.game.id ? -1 : 1)
}

// The series as they were after so many of those games, by letter:
//   { round, sides: [{ team, seed, wins, won, lost, playing, locked }, ...] }
// A side that wasn't known yet has no team.
function after(spring, games, count) {
  const from = feeders(spring.series), at = {}
  const played = games.slice(0, count)
  const isOver = letter => at[letter].left === 0
  spring.series.slice().sort((a, b) => a.round - b.round).forEach(({ letter, round, won, sides, games: own }) => {
    const seen = played.filter(entry => entry.letter === letter).map(({ game }) => game.score)
    const left = won < 0 ? -1 : own.length - seen.length, over = left === 0
    const known = from[letter].map(earlier => !earlier || isOver(earlier))
    at[letter] = {
      round, left,
      sides: sides.map(({ team, seed }, i) => !known[i]
        ? { team: null, seed: "", wins: 0, won: false, lost: false, playing: false, locked: false }
        : {
          team, seed, wins: seen.filter(score => score[i] > score[1 - i]).length,
          won: over && won === i, lost: over && won === 1 - i, playing: known[0] && known[1], locked: true
        })
    }
  })
  return at
}

// Where each series goes: { places: { A: { column, y } }, left, right }, with
// the final in column 0, those before it out to both sides, and y from 0 to 1.
// A side of the final that nothing leads to takes no room.
function layout(series, from) {
  const places = {}, final = series.reduce((last, one) => one.round >= last.round ? one : last)
  const roundOf = {}
  series.forEach(({ letter, round }) => { roundOf[letter] = round })
  const before = letter => from[letter].filter(Boolean).sort()
  const leaves = letter => before(letter).reduce((sum, one) => sum + leaves(one), 0) || 1

  function place(letter, side, top, share) {
    const children = before(letter)
    let next = top
    children.forEach(child => {
      place(child, side, next, share)
      next += leaves(child) * share
    })
    const y = children.length ? children.reduce((sum, child) => sum + places[child].y, 0) / children.length
      : top + share / 2
    places[letter] = { column: side * (final.round - roundOf[letter]), y }
  }

  // West on the left, which is the later letter.
  const [last, first] = before(final.letter).reverse()
  if (last) place(last, -1, 0, 1 / leaves(last))
  if (first) place(first, 1, 0, 1 / leaves(first))
  places[final.letter] = { column: 0, y: 0.5 }
  const columns = Object.values(places).map(({ column }) => column)
  return { places, final: final.letter, left: -Math.min(...columns), right: Math.max(...columns) }
}
