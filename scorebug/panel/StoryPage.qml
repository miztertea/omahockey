import QtQuick
import qs.Commons
import "../../lib/Format.js" as Format
import "../parts"

// One of a team's stories: how it starts, and the rest a click away.
Column {
  id: page

  required property var bug
  required property var story           // see Clubs.js

  spacing: bug.px(10)

  Picture {
    bug: page.bug
    width: parent.width; height: Math.round(width * 9 / 16)
    address: page.story.picture.replace("size20", "size40")
    fillMode: Image.PreserveAspectCrop
  }
  Line { text: Format.date(page.story.at, page.bug.locale); size: 18; color: page.bug.gold }
  Line { text: page.story.title; size: 28; color: "#FFFFFF" }
  Line { visible: text !== ""; text: page.story.summary; size: 20; bold: false; color: "#BDBDBD" }
  Pill {
    bug: page.bug
    text: page.bug.strings.t("story.read")
    onClicked: Util.execArgv(["xdg-open", page.story.link])
  }

  component Line: BugText { bug: page.bug; width: page.width; wrapMode: Text.WordWrap }
}
