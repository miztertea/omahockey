import QtQuick

// Puts a page of settings back the way it came. Asks once more before it does.
TextButton {
  id: button

  property SettingsPage page: null

  enabled: page?.altered ?? false
  opacity: enabled ? 1 : 0.4
  text: !page ? "" : sure.running ? page.strings.t("defaults.sure")
    : page.strings.t("defaults.reset").arg(page.strings.t("tab." + page.name))
  // Never for another page than it was asked on.
  onPageChanged: sure.stop()
  onClicked: {
    if (!sure.running) return sure.restart()
    sure.stop()
    page.restore()
  }
  Timer { id: sure; interval: 4000 }
}
