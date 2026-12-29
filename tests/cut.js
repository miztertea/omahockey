// node tests/cut.js [folder]
//
// Rebuilds tests/scenes/scenes.jsonl.gz, the short pieces of real games that the tests play: the list is in
// tests/scenes/scenes.json, and the recordings it cuts from are in the folder, recordings/ by default.
// The result is a recording as record.js writes it, with all scenes beginning at once, each a game of its
// own. Teams, players and ids are made up; the clock readings are real.
const fs = require("node:fs"), path = require("node:path"), zlib = require("node:zlib")
const { load } = require("./recording")
const { TEAMS } = require("./league/teams")

const DIR = path.join(__dirname, "scenes"), OUT = path.join(DIR, "scenes.jsonl.gz")
const T0 = 1800000000000, DAY = "2027-01-15", MINUTE = 60000
const PLAYS = ["goal", "penalty", "delayed-penalty", "stoppage", "faceoff", "period-start", "period-end", "game-end"]
const DETAILS = ["eventOwnerTeamId", "scoringPlayerId", "scoringPlayerTotal", "assist1PlayerId", "assist2PlayerId",
  "committedByPlayerId", "descKey", "duration", "typeCode"]
const PEOPLE = ["scoringPlayerId", "assist1PlayerId", "assist2PlayerId", "committedByPlayerId"]

const pick = (from, keys) => Object.fromEntries(keys.filter(key => from?.[key] !== undefined)
  .map(key => [key, from[key]]))
const clockText = left => `${String(Math.floor(left / 60)).padStart(2, "0")}:${String(left % 60).padStart(2, "0")}`
const leftOf = text => text.split(":").reduce((minutes, seconds) => minutes * 60 + Number(seconds), 0)

// Only what the plugin reads. The last play stays whatever it is: it says who's on the ice.
function trim(raw) {
  const team = side => pick(side, ["id", "abbrev", "score", "sog"])
  const plays = (raw.plays ?? []).filter((play, i, all) => PLAYS.includes(play.typeDescKey) || i === all.length - 1)
    .map(play => ({
      ...pick(play, ["eventId", "typeDescKey", "timeInPeriod", "timeRemaining", "situationCode"]),
      periodDescriptor: pick(play.periodDescriptor, ["number", "periodType"]),
      ...(play.details && { details: pick(play.details, DETAILS) })
    }))
  return {
    ...pick(raw, ["id", "startTimeUTC", "gameState", "gameScheduleState", "situation"]),
    awayTeam: team(raw.awayTeam), homeTeam: team(raw.homeTeam),
    periodDescriptor: pick(raw.periodDescriptor, ["number", "periodType", "maxRegulationPeriods"]),
    clock: pick(raw.clock, ["timeRemaining", "secondsRemaining", "running", "inIntermission"]),
    ...(raw.plays && { plays, rosterSpots: raw.rosterSpots })
  }
}

// ---- What there was no recording of ----------------------------------------

// Each takes the copies of a scene, as { minute, raw }, and changes them from its minute on.
const after = (copies, edit) => copies.filter(copy => copy.minute >= (edit.from ?? 0))
const setClock = (raw, left) => Object.assign(raw.clock, { secondsRemaining: left, timeRemaining: clockText(left) })

const EDITS = {
  // The league puts the clock back up while it stands.
  putBack(copies, edit) {
    const later = after(copies, edit), { period, left } = {
      period: later[0].raw.periodDescriptor.number, left: later[0].raw.clock.secondsRemaining
    }
    for (const { raw } of later) {
      if (raw.periodDescriptor.number !== period) continue
      setClock(raw, raw.clock.secondsRemaining + edit.add)
      for (const play of raw.plays) {
        const at = leftOf(play.timeRemaining)
        if (play.periodDescriptor.number !== period || at > left) continue
        play.timeRemaining = clockText(at + edit.add)
        play.timeInPeriod = clockText(1200 - at - edit.add)
      }
    }
  },
  takeBack(copies, edit) {
    const later = after(copies, edit)
    const goal = later[0].raw.plays.findLast(play => play.typeDescKey === "goal")
    for (const { raw } of later) {
      raw.plays = raw.plays.filter(play => play.eventId !== goal.eventId)
      const team = [raw.awayTeam, raw.homeTeam].find(side => side.id === goal.details.eventOwnerTeamId)
      team.score--
    }
  },
  // Who's on the ice, and for how long more.
  ice(copies, edit) {
    const later = after(copies, edit), start = later[0].raw.clock.secondsRemaining
    for (const { raw } of later) {
      const left = edit.seconds && edit.seconds - (start - raw.clock.secondsRemaining)
      raw.situation = { situationCode: edit.code, ...(left > 0 && { secondsRemaining: left }) }
    }
  },
  // The latest penalty there is at the first of them lasts two minutes more.
  doubleMinor(copies, edit) {
    const later = after(copies, edit)
    const one = later[0].raw.plays.findLast(play => play.typeDescKey === "penalty")
    for (const { raw } of later) {
      raw.plays.filter(play => play.eventId === one.eventId).forEach(play => { play.details.duration = 4 })
    }
  },
  // The penalties at one time are for fighting.
  fights(copies, edit) {
    for (const { raw } of copies) {
      for (const play of raw.plays) {
        if (play.typeDescKey !== "penalty" || play.timeInPeriod !== edit.at) continue
        Object.assign(play.details, { descKey: "fighting", typeCode: "MAJ", duration: 5 })
      }
    }
  },
  // The end of the third period is an overtime: five minutes of it.
  overtime(copies) {
    const relabel = descriptor => Object.assign(descriptor, { number: 4, periodType: "OT" })
    for (const { raw } of copies) {
      relabel(raw.periodDescriptor)
      raw.plays = raw.plays.filter(play => play.periodDescriptor.number !== 3 || leftOf(play.timeRemaining) <= 300)
      for (const play of raw.plays.filter(play => play.periodDescriptor.number === 3)) {
        relabel(play.periodDescriptor)
        play.timeInPeriod = clockText(300 - leftOf(play.timeRemaining))
      }
    }
  },
  // Over, and nothing moves from here on.
  final(copies, edit) {
    const later = after(copies, edit), last = { ...later[0].raw, gameState: "FINAL" }
    later.forEach(copy => { copy.raw = structuredClone(last) })
  }
}

// ---- Under other names -----------------------------------------------------

function disguise(raws, teams) {
  const sides = ["awayTeam", "homeTeam"], ids = new Map(), people = new Map()
  const person = id => people.get(id) ?? people.set(id, 9100001 + people.size).get(id)
  return raws.map(raw => {
    const copy = structuredClone(raw)
    sides.forEach((side, i) => {
      ids.set(copy[side].id, i + 1)
      Object.assign(copy[side], { id: i + 1, abbrev: teams[i].abbrev })
      if (copy.situation?.[side]) copy.situation[side] = { ...copy.situation[side], abbrev: teams[i].abbrev }
    })
    if (!copy.plays) return copy
    const used = new Set()
    for (const { details } of copy.plays) {
      if (!details) continue
      if (details.eventOwnerTeamId !== undefined) details.eventOwnerTeamId = ids.get(details.eventOwnerTeamId)
      for (const key of PEOPLE.filter(key => details[key] !== undefined)) {
        used.add(details[key])
        details[key] = person(details[key])
      }
    }
    copy.rosterSpots = (raw.rosterSpots ?? []).filter(spot => used.has(spot.playerId)).map(spot => {
      const id = person(spot.playerId), n = id - 9100000
      return { teamId: ids.get(spot.teamId), playerId: id, firstName: { default: "Sam" },
        lastName: { default: "Skater" + n }, sweaterNumber: n % 100 }
    })
    return copy
  })
}

// ---- Cutting ---------------------------------------------------------------

function cut(folder = path.join(__dirname, "..", "recordings")) {
  const scenes = JSON.parse(fs.readFileSync(path.join(DIR, "scenes.json"), "utf8"))
  const recordings = new Map()
  const recordingOf = stamp => recordings.get(stamp) ?? recordings.set(stamp, load(path.join(folder,
    fs.readdirSync(folder).find(name => name.startsWith(stamp) && name.endsWith(".jsonl.gz"))))).get(stamp)

  const games = [], lines = [], schedule = []
  scenes.forEach((scene, i) => {
    const recording = recordingOf(scene.recording), real = recording.games[scene.game - 1]
    const id = 2099020001 + i, teams = [TEAMS[i * 2 % TEAMS.length], TEAMS[(i * 2 + 1) % TEAMS.length]]
    const [away, home] = teams.map(team => team.abbrev)
    const start = new Date(T0 - 60 * MINUTE).toISOString()
    games.push({ id, day: DAY, start, away, home, scene: scene.name })
    schedule.push({ id, startTimeUTC: start, gameState: "LIVE", gameScheduleState: "OK",
      awayTeam: { id: 1, abbrev: away }, homeTeam: { id: 2, abbrev: home } })

    const zero = recording.start + Math.round(scene.from * 60) * 1000, skip = scene.skip ?? []
    const skipped = minute => skip.reduce((ms, [a, b]) => ms + (minute >= b ? Math.round((b - a) * 60) * 1000 : 0), 0)
    const isLeftOut = minute => skip.concat(scene.drop ?? []).some(([a, b]) => minute >= a && minute < b)
    const feed = scene.feed === "scores" ? `score/${real.day}` : `gamecenter/${real.id}/play-by-play`
    let etag = ""
    const copies = recording.feeds[feed].flatMap(look => {
      const minute = (look.at - recording.start) / MINUTE
      // Only the first sight of each copy.
      if (look.status !== 200 || look.h.etag === etag || look.at < zero || minute >= scene.to) return []
      etag = look.h.etag
      if (isLeftOut(minute)) return []
      const body = JSON.parse(look.body)
      const raw = trim(scene.feed === "scores" ? body.games.find(game => game.id === real.id) : body)
      return [{ minute, raw, look }]
    })
    for (const edit of scene.edits ?? []) EDITS[edit.op](copies, edit)

    const disguised = disguise(copies.map(copy => ({ ...copy.raw, id, startTimeUTC: start })), teams)
    copies.forEach(({ minute, look }, n) => {
      // Times and stamps move together, by whole seconds.
      const shift = T0 - zero - skipped(minute)
      const stamped = look.h.etag.replace(/^W\/"([0-9a-f]{8})\b/,
        (all, hex) => `W/"${(parseInt(hex, 16) + shift / 1000).toString(16)}`)
      const body = scene.feed === "scores" ? { games: [disguised[n]] } : disguised[n]
      lines.push({ t: look.t + shift, ms: look.ms, path: scene.feed === "scores" ? `score/${DAY}/${id}`
        : `gamecenter/${id}/play-by-play`, status: 200, h: { ...look.h, etag: stamped, date: undefined },
      body: JSON.stringify(body) })
    })
  })
  const head = { v: 1, t: T0, games }
  lines.unshift({ t: T0, ms: 0, path: "schedule/now", status: 200, h: { "cache-control": "max-age=60" },
    body: JSON.stringify({ gameWeek: [{ date: DAY, games: schedule }] }) })
  lines.sort((a, b) => a.t - b.t)
  fs.writeFileSync(OUT, zlib.gzipSync([head, ...lines].map(line => JSON.stringify(line)).join("\n") + "\n",
    { level: 9 }))
  return { scenes: scenes.length, copies: lines.length - 1, bytes: fs.statSync(OUT).size }
}

if (require.main === module) console.log(cut(process.argv[2]))
