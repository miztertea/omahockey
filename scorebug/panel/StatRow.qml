import QtQuick
import qs.Commons as Commons

// One of the numbers in Details.js, for both teams.
Versus {
  id: row

  required property var stat            // { key, away, home, part, ranks }
  readonly property var strings: bug.strings

  // ranks are places in the league, for the season's numbers.
  function words(value, rank) {
    const { key } = stat, number = (n, decimals) => Commons.I18n.formatNumber(n, decimals)
    const said = key === "faceoffWinningPctg" ? strings.t("percent").arg(number(Math.round(value * 100)))
      : key === "ppPctg" || key === "pkPctg" ? strings.t("percent").arg(number(value * 100, 1))
      : key.endsWith("PerGamePlayed") ? number(value, 2) : String(value)
    return rank ? strings.t("stat.ranked").arg(said).arg(rank) : said
  }

  label: strings.t("stat." + stat.key)
  away: words(stat.away, stat.ranks?.[0]); home: words(stat.home, stat.ranks?.[1])
  compared: true; part: stat.part
}
