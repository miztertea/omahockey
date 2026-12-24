import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A titled part of a page.
Column {
  id: section
  property string title: ""
  property string about: ""
  width: parent ? parent.width : 0
  spacing: Style.space(12)
  Column {
    width: parent.width
    spacing: Style.space(4)
    Heading { text: section.title }
    About { visible: section.about !== ""; text: section.about }
  }
}
