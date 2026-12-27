import QtQuick
import "../../lib/Format.js" as Format
import "../parts"

// After the game: its three stars, and the highlights.
Column {
  id: page

  required property var bug
  readonly property var strings: bug.strings
  readonly property var details: bug.details
  readonly property var stars: details?.stars ?? []
  signal opened(var what)

  spacing: bug.px(10)

  Row {
    id: cards
    width: parent.width
    spacing: page.bug.px(8)
    visible: page.stars.length > 0
    Repeater {
      model: page.stars
      delegate: Rectangle {
        id: card
        required property var modelData
        required property int index
        width: (cards.width - 2 * cards.spacing) / 3; height: page.bug.px(84)
        radius: page.bug.px(6)
        color: Qt.rgba(1, 1, 1, 0.06)
        Photo {
          id: photo
          x: page.bug.px(8); anchors.verticalCenter: parent.verticalCenter
          width: page.bug.px(66); height: width
          bug: page.bug
          team: card.modelData.team; photo: card.modelData.photo
        }
        Column {
          anchors.left: photo.right; anchors.leftMargin: page.bug.px(10)
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          BugText { bug: page.bug; text: "★".repeat(card.index + 1); size: 18; color: page.bug.gold }
          BugText {
            bug: page.bug
            width: parent.width
            elide: Text.ElideRight
            text: card.modelData.who
            size: 21
            color: "#FFFFFF"
          }
          BugText {
            bug: page.bug
            text: card.modelData.goalie ? page.strings.t("recap.saved").arg(Format.saves(card.modelData.saved))
              : page.strings.t("recap.points").arg(card.modelData.goals).arg(card.modelData.assists)
            size: 18
            bold: false
            color: "#9A9A9A"
          }
        }
      }
    }
  }
  Row {
    spacing: page.bug.px(8)
    component Video: Pill {
      property string video: ""
      required property string title
      bug: page.bug
      visible: video !== ""
      text: "▶  " + title
      onClicked: page.opened({ video, title })
    }
    Video { video: page.details?.recap ?? ""; title: page.strings.t("recap.short") }
    Video { video: page.details?.condensed ?? ""; title: page.strings.t("recap.condensed") }
  }
  BugText {
    bug: page.bug
    visible: !page.stars.length && !page.details?.recap
    text: page.strings.t(page.details ? "recap.none" : "panel.loading")
    size: 20
    bold: false
    color: "#9A9A9A"
  }
}
