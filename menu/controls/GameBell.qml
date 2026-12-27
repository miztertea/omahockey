// The bell of one game, which says what a click does.
Bell {
  required property var strings
  tooltipText: strings.t(on ? "button.quiet" : "button.follow")
}
