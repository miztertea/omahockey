import QtQuick
import qs.Commons
import qs.Commons as Commons

// A titled part of a page, on a card.
Card {
  id: section

  property string title: ""
  property string about: ""
  property color accent: Commons.Color.accent
  default property alias content: parts.data
  property alias corner: corner.data    // beside the title, at the far end
  readonly property real inset: Style.space(16)

  width: parent.width
  height: parts.height + 2 * inset

  Rectangle {
    y: section.inset
    width: Style.space(3); height: heading.height
    color: section.accent
  }
  Row {
    id: corner
    anchors { right: parent.right; rightMargin: section.inset }
    y: section.inset + (titles.height - height) / 2
    z: 1                                // for what the buttons say
  }
  Column {
    id: parts
    x: section.inset; y: section.inset
    width: parent.width - 2 * section.inset
    spacing: Style.space(12)

    Column {
      id: titles
      width: parent.width - corner.width
      spacing: Style.space(4)
      Heading { id: heading; text: section.title; color: section.accent; fontSize: Style.font.title }
      About { visible: text !== ""; text: section.about }
    }
  }
}
