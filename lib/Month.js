.pragma library

// The days of a month, as times at noon where you are: no day is skipped or
// repeated when the clocks change.

function noon(ms, days = 0) {
  const date = new Date(ms)
  return new Date(date.getFullYear(), date.getMonth(), date.getDate() + days, 12).getTime()
}

// The first of the month that's so many away.
function first(ms, months = 0) {
  const date = new Date(ms)
  return new Date(date.getFullYear(), date.getMonth() + months, 1, 12).getTime()
}

// Whole weeks that cover it, starting on firstDay, 0 for Sunday.
function days(ms, firstDay) {
  const from = first(ms), before = (new Date(from).getDay() - firstDay + 7) % 7
  const length = Math.round((first(ms, 1) - from) / 86400000)
  return Array.from({ length: Math.ceil((before + length) / 7) * 7 }, (_, i) => noon(from, i - before))
}

// What's left of it from this day's week on, and as far into the next as makes
// five weeks.
function ahead(ms, firstDay) {
  const month = days(ms, firstDay), left = month.slice(Math.floor(month.indexOf(noon(ms)) / 7) * 7)
  return Array.from({ length: Math.max(35, left.length) }, (_, i) => noon(left[0], i))
}

// "2027-01-16", as the league writes them.
function key(ms) {
  const date = new Date(ms), two = n => String(n).padStart(2, "0")
  return [date.getFullYear(), two(date.getMonth() + 1), two(date.getDate())].join("-")
}

// Games by your own day. Without a time, by the league's.
function byDay(games) {
  const found = {}
  games.forEach(game => {
    const day = game.tbd ? game.day : key(game.start)
    found[day] = (found[day] ?? []).concat(game)
  })
  return found
}
