import QtQuick
import Quickshell.Io
import "Springs.js" as Springs
import "Teams.js" as Teams

// The playoffs of every year there were any: those that came with the plugin,
// and from the league what has been played since. See Springs.js.
Item {
  id: history

  property string api: "https://api-web.nhle.com/v1/"
  property string recordsApi: "https://records.nhl.com/site/api/"
  property alias protocols: since.protocols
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
  function spring(year) { return since.found[year]?.value ?? Springs.unpack(file, year) }

  FileView {
    id: springsFile
    path: Qt.resolvedUrl("springs.json").toString().replace("file://", "")
    blockLoading: true
  }

  Lookup {
    id: since
    readonly property var missed: Array.from({ length: Math.max(0, history.current - history.newest) },
      (_, i) => String(history.newest + 1 + i)).filter(year => history.begun || year !== String(history.current))
    readonly property string season: `${Number(topic) - 1}${topic}`
    topic: missed.find(year => !found[year]) ?? missed[missed.length - 1] ?? ""
    readonly property string schedule: history.api + "schedule/playoff-series/" + season + "/"
    pages: [
      history.api + "playoff-bracket/" + topic,
      history.recordsApi + "award-details?cayenneExp=trophyId=7%20and%20seasonId=" + season,
      history.api + "skater-stats-leaders/" + season + "/3?categories=points&limit=1"
    ].concat("abcdefghijklmno".split("").map(letter => schedule + letter))
    read: (bracket, awards, leaders, ...schedules) =>
      Springs.parse(Number(topic), Teams.colors, bracket, schedules, { awards, leaders })
  }
}
