import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The bell of a game, or of a team: on, it comes up by itself and notifies.
PanelActionButton {
  property bool on: false

  focusable: true
  foreground: on ? Commons.Color.accent : Commons.Color.popups.text
  iconText: on ? "\u{F009A}" : "\u{F0A91}"        // bell, and one crossed out
  opacity: on ? 1 : 0.7
  fontSize: Style.font.icon
  size: Style.space(26)
}
