import QtQuick
import qs.Commons

// A titled part of a page.
Column {
  id: section

  property string title: ""
  property string about: ""

  width: parent.width
  spacing: Style.space(12)

  Column {
    width: parent.width
    spacing: Style.space(4)
    Heading { text: section.title }
    About { visible: text !== ""; text: section.about }
  }
}
