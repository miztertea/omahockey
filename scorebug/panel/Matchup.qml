import QtQuick
import "../../lib"
import "../parts"

// The two teams, over what compares them.
Item {
  id: matchup

  required property var bug
  width: parent.width; height: bug.px(44)

  Logo {
    width: height * 1.5; height: parent.height
    source: matchup.bug.away.kit.logo
  }
  Logo {
    anchors.right: parent.right
    width: height * 1.5; height: parent.height
    source: matchup.bug.home.kit.logo
  }
  BugText {
    bug: matchup.bug
    anchors.centerIn: parent
    text: matchup.bug.strings.t("matchup").arg(matchup.bug.away.abbrev).arg(matchup.bug.home.abbrev)
    size: 24
    color: "#FFFFFF"
  }
}
