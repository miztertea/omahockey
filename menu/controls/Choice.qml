import QtQuick

// One of the settings with a few answers, by its key.
Item {
  id: choice

  required property SettingsPage page
  required property string key
  required property var values
  // What an answer is called, and what to save for it.
  property var nameOf: value => page.strings.t(key + "." + value)
  property var changeFor: value => ({ [key]: value })

  width: parent.width
  height: buttons.implicitHeight

  Label { text: choice.page.strings.t("option." + choice.key); anchors.verticalCenter: parent.verticalCenter }
  Buttons {
    id: buttons
    anchors.right: parent.right
    // The buttons know their answers as text.
    options: choice.values.map(value => ({ value: String(value), label: choice.nameOf(value) }))
    value: String(choice.page.config[choice.key])
    onChanged: picked => {
      const value = choice.values.find(v => String(v) === picked)
      choice.page.changed(choice.changeFor(value))
    }
  }
}
