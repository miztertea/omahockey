import QtQuick
import Quickshell.Io
import "../lib/Paths.js" as Paths
import "Springs.js" as Springs
import "Teams.js" as Teams

// The playoffs of every year there were any: those that came with the plugin,
// and from the league what has been played since. See Springs.js.
Item {
  id: history

  required property string api
  required property string recordsApi
  property alias traffic: since.traffic
  required property int current         // this season's year
  required property bool begun          // and whether its playoffs have

  readonly property var file: JSON.parse(springsFile.text())
  readonly property int newest: Springs.years(file).pop()
  // Who won each, by year.
  readonly property var champions: {
    const all = Springs.champions(file)
    Object.keys(since.found).forEach(year => {
      const winner = Springs.champion(since.found[year].value)
      if (winner) all[year] = winner
    })
    return all
  }
  function spring(year) { return Springs.unpack(file, year) ?? since.found[year]?.value ?? null }

  FileView {
    id: springsFile
    path: Paths.of(Qt.resolvedUrl("springs.json"))
    blockLoading: true
  }

  Lookup {
    id: since
    readonly property var missed: Array.from({ length: Math.max(0, history.current - history.newest) },
      (_, i) => String(history.newest + 1 + i)).filter(year => history.begun || year !== String(history.current))
    readonly property string season: `${Number(topic) - 1}${topic}`
    topic: missed.find(year => !found[year]) ?? missed[missed.length - 1] ?? ""
    readonly property string schedule: history.api + "schedule/playoff-series/" + season + "/"
    // What's over stays as it is.
    minutes: Number(topic) === history.current ? 30 : 1e6
    pages: [
      history.api + "playoff-bracket/" + topic,
      history.recordsApi + "award-details?cayenneExp=trophyId=7%20and%20seasonId=" + season,
      history.api + "skater-stats-leaders/" + season + "/3?categories=points&limit=1"
    ].concat("abcdefghijklmno".split("").map(letter => schedule + letter))
    // Who scored the winner comes with the file, as it takes the last game's own page.
    // A series that's won has games. Without, that page didn't come: again in a minute.
    read: (bracket, awards, leaders, ...schedules) => {
      const spring = Springs.parse(Number(topic), Teams.colors, bracket, schedules, { awards, leaders })
      return spring?.series.some(({ won, games }) => won >= 0 && !games.length) ? null : spring
    }
  }
}
