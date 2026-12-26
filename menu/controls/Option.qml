// One of the settings that's on or off, by its key.
Switch {
  required property SettingsPage page
  required property string key

  label: page.strings.t("option." + key)
  checked: page.config[key]
  onToggled: on => page.changed({ [key]: on })
}
