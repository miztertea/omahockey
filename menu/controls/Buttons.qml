import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A row of buttons with one of them on.
ButtonGroup {
  spacing: Style.space(4)
  foreground: Commons.Color.popups.text
  // The hover color, unseen: from a solid one, the fade to it would flash.
  background: Util.alpha(Style.hoverFillFor(foreground, accent), 0)
}
