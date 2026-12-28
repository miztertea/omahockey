// One of the settings with a few answers that go from less to more, by its key:
// a slider with a notch for each.
Slide {
  id: steps

  required property var values
  // What an answer is called.
  property var labelOf: value => page.strings.t(key + "." + value)
  signal picked(var value)

  nameOf: index => labelOf(values[Math.round(index)])
  maximum: values.length - 1
  integer: true
  step: 1
  notches: values.length
  value: values.indexOf(page.config[key])
  suggested: values.indexOf(page.defaults[key])
  onReleased: index => {
    const value = values[Math.round(index)]
    page.changed({ [key]: value })
    picked(value)
  }
}
