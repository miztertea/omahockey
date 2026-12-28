import QtQuick
import qs.Commons

// One of the settings with a few answers, by its key.
Item {
  id: choice

  required property SettingsPage page
  required property string key
  required property var values
  // What an answer is called, and what to save for it.
  property var nameOf: value => page.strings.t(key + "." + value)
  property var changeFor: value => ({ [key]: value })

  // Side by side, or one above the other if that's too much for the page.
  readonly property bool tall: question.implicitWidth + answers.width + Style.space(12) > width

  width: parent.width
  height: tall ? answers.y + answers.height : answers.height

  Label {
    id: question
    text: choice.page.strings.t("option." + choice.key)
    y: choice.tall ? 0 : (answers.height - height) / 2
  }
  Segments {
    id: answers
    anchors.right: parent.right
    y: choice.tall ? question.height + Style.space(6) : 0
    // They come back as text.
    options: choice.values.map(value => ({ value: String(value), label: choice.nameOf(value) }))
    value: String(choice.page.config[choice.key])
    onPicked: picked => {
      const value = choice.values.find(v => String(v) === picked)
      choice.page.changed(choice.changeFor(value))
    }
  }
}
