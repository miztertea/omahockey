// A pretend NHL, for the tests: an evening that moves along each time you look.
const http = require("node:http")

const HOUR = 3600000, day = "2026-12-26", nextDay = "2027-01-02", lastDay = "2026-12-19"
const IDS = {
  car: "2026020001", bos: "2026020002", dal: "2026020003", next: "2026020004", edm: "2026020005", van: "2026020006",
  over: "2026020007", past: "2026020008", far: "2026020009", moved: "2026020010"
}
const opened = Date.now()

function game(id, away, home, hours, gameState, awayScore, homeScore, secondsRemaining) {
  return {
    id: Number(id), startTimeUTC: new Date(opened + hours * HOUR).toISOString(), gameState, gameScheduleState: "OK",
    awayTeam: { id: 1, abbrev: away, score: awayScore, sog: 9 },
    homeTeam: { id: 2, abbrev: home, score: homeScore, sog: 9 },
    periodDescriptor: { number: 3, periodType: "REG" }, clock: { secondsRemaining, running: true }
  }
}

// On the nth look: CAR scores on the 3rd and wins on the 8th, BOS scores on the
// 3rd, DAL's goes to overtime on the 3rd, and EDM's starts on the 3rd. VAN's is
// ten minutes off, and OTT's has been over for a while. EDM's is five minutes off
// until then: longer than all the tests take, or the last of them would miss it.
const car = n => game(IDS.car, "NYR", "CAR", -2, n >= 8 ? "FINAL" : "LIVE", 1, n >= 3 ? 3 : 2, 500 - n)
const bos = n => game(IDS.bos, "BOS", "TOR", -2, "LIVE", n >= 3 ? 1 : 0, 0, 500 - n)
const dal = n => ({
  ...game(IDS.dal, "DAL", "STL", -2, "LIVE", 5, 5, 300 - n),
  periodDescriptor: n >= 3 ? { number: 4, periodType: "OT" } : { number: 3, periodType: "REG" }
})
const edm = n => game(IDS.edm, "CGY", "EDM", n >= 3 ? 0 : 1 / 12, n >= 3 ? "LIVE" : "PRE", 0, 0, 1200)
const van = () => game(IDS.van, "SEA", "VAN", 1 / 6, "FUT")
const over = () => game(IDS.over, "OTT", "NJD", -4, "FINAL", 2, 1, 0)

const pages = {
  "schedule/now": () => ({
    previousStartDate: lastDay, nextStartDate: nextDay,
    gameWeek: [{ date: day, games: [car(1), bos(1), dal(1), edm(1), van(), over()] }]
  }),
  // Points on to now, as the league's does.
  ["schedule/" + lastDay]: () => ({
    previousStartDate: "2026-12-12", nextStartDate: day,
    gameWeek: [{ date: lastDay, games: [game(IDS.past, "CAR", "PHI", -160, "OFF", 4, 1)] }]
  }),
  "schedule/2026-12-12": () => ({ previousStartDate: "2026-12-05", gameWeek: [] }),
  "schedule/2026-12-05": () => ({ previousStartDate: "2026-11-28", gameWeek: [] }),
  "schedule/2026-11-28": () => ({ previousStartDate: "2026-11-21", gameWeek: [] }),
  ["schedule/" + nextDay]: () => ({
    nextStartDate: "2027-01-09", gameWeek: [{ date: nextDay, games: [game(IDS.next, "CAR", "BOS", 160, "FUT")] }]
  }),
  "schedule/2027-01-09": () => ({ nextStartDate: "2027-01-16", gameWeek: [] }),
  "schedule/2027-01-16": () => ({ nextStartDate: "2027-01-23", gameWeek: [] }),
  "schedule/2027-01-23": () => ({
    gameWeek: [{ date: "2027-01-23", games: [game(IDS.far, "SEA", "VGK", 660, "FUT")] }]
  }),
  [`gamecenter/${IDS.edm}/play-by-play`]: edm,
  [`gamecenter/${IDS.moved}/landing`]: () => ({ ...game(IDS.moved, "EDM", "CGY", 900, "FUT"), gameDate: "2027-02-02" }),
  ["score/" + day]: n => ({ games: [car(1), bos(n), dal(n), edm(n), van()] }),
  [`gamecenter/${IDS.car}/play-by-play`]: n => {
    const game = car(n)
    // Gone at the final, as the league's are.
    if (game.gameState === "LIVE") game.homeTeam.radioLink = "https://example.invalid/car.m3u8"
    return { ...game, plays: [] }
  },
  [`gamecenter/${IDS.bos}/play-by-play`]: () => ({ ...bos(9), plays: [] }),
  [`gamecenter/${IDS.dal}/play-by-play`]: n => {
    const game = dal(n)
    game.awayTeam.radioLink = "https://example.invalid/dal.m3u8"
    return { ...game, plays: [] }
  },
  [`gamecenter/${IDS.over}/play-by-play`]: () => ({ ...over(), plays: [] }),
  [`gamecenter/${IDS.next}/landing`]: () => ({
    id: Number(IDS.next), gameState: "FUT", awayTeam: { id: 1, abbrev: "CAR" }, homeTeam: { id: 2, abbrev: "BOS" },
    tvBroadcasts: [{ network: "HHN" }]
  }),
  [`gamecenter/${IDS.next}/right-rail`]: () => ({ last10Record: {
    awayTeam: { pastGameResults: [{ gameResult: "SOW" }, { gameResult: "L" }] }
  } }),
  [`gamecenter/${IDS.car}/landing`]: () => ({ id: Number(IDS.car), gameState: "LIVE" }),
  [`gamecenter/${IDS.bos}/landing`]: () => ({ id: Number(IDS.bos) }),
  // A minutes milestone isn't one of ours.
  "/stats/milestones/skaters": () => ({ data: [
    { playerId: 8475791, lastName: "Hall", teamAbbrev: "CAR", gameTypeId: 2, milestone: "Assists", milestoneAmount: 500,
      assists: 499 }
  ] }),
  "/stats/milestones/goalies": () => ({ data: [
    { playerId: 8481611, lastName: "Kochetkov", teamAbbrev: "CAR", gameTypeId: 2, milestone: "Minutes Played",
      milestoneAmount: 9000 }
  ] }),
  "/records/all-time-record-vs-franchise?cayenneExp=teamId=2%20and%20opponentTeamId=1": () => ({
    data: [{ gameTypeId: 2, totalWins: 3, totalLosses: 1 }]
  }),
  // Nothing on how anyone skates, or in the rafters.
  "player/8475791/landing": () => ({ playerId: 8475791, lastName: { default: "Hall" }, position: "L" }),
  "roster/CAR/current": () => ({ forwards: [{ id: 8475791, lastName: { default: "Hall" }, positionCode: "L" }] }),
  "standings/now": () => ({
    standings: [{
      seasonId: 20262027, clinchIndicator: "x", teamAbbrev: { default: "CAR" }, wins: 22, losses: 4, otLosses: 3
    }]
  }),
  "playoff-bracket/2027": () => ({
    series: [{
      seriesLetter: "C", topSeedTeam: { abbrev: "CAR" }, topSeedRankAbbrev: "D1", topSeedWins: 0,
      bottomSeedTeam: { abbrev: "BUF" }, bottomSeedRankAbbrev: "WC2", bottomSeedWins: 0
    }]
  })
}

// Any server on a port of its own: { base, stop }.
async function listen(answer) {
  const server = http.createServer(answer)
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve))
  server.unref()                        // a failed test doesn't wait for it
  return {
    base: "http://127.0.0.1:" + server.address().port,
    stop() { server.close(); server.closeAllConnections() }
  }
}

// The evening above, with how often each page was asked for in looks.
async function openLeague() {
  const looks = {}
  const server = await listen(({ url }, response) => {
    const logo = /^\/logo\/([A-Z]{3})[0-9_-]*_dark\.svg$/.exec(url), page = url.replace("/v1/", "")
    looks[page] = (looks[page] || 0) + 1
    if (logo && logo[1] === "BOS") return response.end("<html>sorry</html>")
    if (logo) return response.end("<svg xmlns='http://www.w3.org/2000/svg'/>")
    // Any day is the first of a week.
    if (!pages[page] && page.startsWith("schedule/2")) return response.end('{"gameWeek":[]}')
    if (!pages[page]) return response.writeHead(404).end()
    response.end(JSON.stringify(pages[page](looks[page])))
  })
  return { ...server, looks }
}

module.exports = { IDS, day, car, game, listen, openLeague }
