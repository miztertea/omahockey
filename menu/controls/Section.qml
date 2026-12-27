import QtQuick
import qs.Commons
import qs.Commons as Commons

// A titled part of a page, on a card.
Card {
  id: section

  property string title: ""
  property string about: ""
  default property alias content: parts.data
  readonly property real inset: Style.space(16)

  width: parent.width
  height: parts.height + 2 * inset

  Rectangle {
    y: section.inset
    width: Style.space(3); height: heading.height
    color: Commons.Color.accent
  }
  Column {
    id: parts
    x: section.inset; y: section.inset
    width: parent.width - 2 * section.inset
    spacing: Style.space(12)

    Column {
      width: parent.width
      spacing: Style.space(4)
      Heading { id: heading; text: section.title }
      About { visible: text !== ""; text: section.about }
    }
  }
}
