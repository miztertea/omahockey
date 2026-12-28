import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../../lib/Settings.js" as Settings

// Puts the open page of the settings back the way it came, or all of them.
Column {
  id: buttons

  required property var strings
  required property var config
  required property string page
  required property string section      // of the bar, which is a setting too
  signal changed(var values)
  signal moved(string section)

  spacing: Style.space(6)

  component Reset: HoldButton {
    required property var pages
    readonly property var fresh: Settings.fresh(pages, buttons.config)
    readonly property bool astray: pages.includes("bar") && buttons.section !== Settings.BAR_HOME
    width: buttons.width
    enabled: astray || Settings.differs(fresh, buttons.config)
    hint: buttons.strings.t("reset.hold")
    onPagesChanged: release()
    onHeld: {
      const wasAstray = astray
      buttons.changed(fresh)
      if (wasAstray) buttons.moved(Settings.BAR_HOME)
    }
  }

  PanelSeparator { foreground: Commons.Color.popups.text }
  Item { width: 1; height: Style.space(2) }
  Reset {
    visible: pages.length > 0
    pages: [buttons.page].filter(page => page in Settings.RESETS)
    text: buttons.strings.t("reset.page").arg(buttons.strings.t("tab." + buttons.page))
  }
  Reset { pages: Object.keys(Settings.RESETS); text: buttons.strings.t("reset.all") }
}
