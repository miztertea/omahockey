import QtQuick
import qs.Commons

// The plugin's long-lived half. The bar widget hands it the settings.
Item {
  id: root

  property var shell: null
  property alias settings: feed.settings
  readonly property alias feed: feed

  Feed { id: feed }

  ShellIpc {
    target: "omahockey"
    function refresh(): string { feed.refresh(); return "ok" }
    function select(id: string): string { return feed.select(id) ? "ok" : "not on now" }
    function state(): string {
      return JSON.stringify({ teams: feed.config.teams, current: feed.current,
        active: feed.activeGames, next: feed.nextGames[0] || null })
    }
  }
}
