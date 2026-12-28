import QtQuick
import qs.Commons

// One of the settings with a few answers, by its key.
Item {
  id: choice

  required property SettingsPage page
  required property string key
  required property var values
  // What an answer is called.
  property var nameOf: value => page.strings.t(key + "." + value)

  // Under the question, if they're too much for beside it.
  readonly property bool tall: answers.widest * values.length > width - page.answersAt

  width: parent.width
  height: answers.y + answers.height

  Label {
    id: question
    text: choice.page.strings.t("option." + choice.key)
    y: choice.tall ? 0 : (answers.height - height) / 2
  }
  Segments {
    id: answers
    x: choice.tall ? 0 : choice.page.answersAt
    y: choice.tall ? question.height + Style.space(6) : 0
    width: parent.width - x
    stretch: true
    options: choice.values.map(value => ({ value, label: choice.nameOf(value) }))
    value: choice.page.config[choice.key]
    onPicked: value => choice.page.changed({ [choice.key]: value })
  }
}
