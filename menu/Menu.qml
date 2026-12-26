import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../lib"
import "../lib/Demo.js" as Demo
import "controls"

// The menu under the bar widget: the schedule, playoffs, scorebug designs and
// settings, in Omarchy's colors and text size.
//
// It's a window that stays put with the card drawn inside it, so the card can
// change size from tab to tab. A popup is resized by the compositor, which shows
// the old page squeezed into the new size on the way.
KeyboardPanel {
  id: menu

  required property var service
  required property var strings
  readonly property var feed: service.feed
  readonly property var director: service.director

  readonly property var tabs: ["schedule", "playoffs", "scorebug", "settings"]
  property string tab: "schedule"
  signal dismissed()

  // "" for the one that's likely wanted.
  function goTo(name) {
    const next = tabs.includes(name) ? name : feed.config.teams.length ? "schedule" : "settings"
    if (next === tab) return
    tab = next
    view.contentY = 0
    arriving.restart()
  }

  onOpenChanged: if (!open) service.playoffsDemo = false
  focusTarget: layout
  padding: Style.spacing.popupPadding + Style.space(10)

  readonly property int targetW: fittedContentWidth(Style.space(tab === "playoffs" ? 1050 : 490))
  contentWidth: targetW
  // Along with the panel's own height, which moves the same way.
  Behavior on contentWidth { enabled: menu.heightLive; EaseOut {} }
  contentHeight: fittedContentHeight(header.height + layout.spacing + view.contentHeight)

  Column {
    id: layout
    anchors.fill: parent
    spacing: Style.space(20)
    Keys.onEscapePressed: menu.dismissed()

    // What there is to see on the left, the settings off to the right.
    Item {
      id: header
      width: parent.width; height: views.height
      TabButtons { id: views; names: menu.tabs.slice(0, 3) }
      TabButtons { anchors.right: parent.right; names: menu.tabs.slice(3) }
    }

    // Scrolls on a screen too short for it.
    Flickable {
      id: view
      // Room for the switches' hover ring, which would be cut off.
      readonly property real ring: Style.space(8)
      width: parent.width + ring; height: parent.height - header.height - parent.spacing
      contentHeight: current.item ? current.item.implicitHeight : 0
      clip: true
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds
      // Switching something off can leave it scrolled past its new end.
      onContentHeightChanged: contentY = Math.max(0, Math.min(contentY, contentHeight - height))
      WheelScroll { flickable: view }

      NumberAnimation {
        id: arriving
        target: view; property: "opacity"; from: 0.3; to: 1
        duration: Style.duration(180); easing.type: Easing.OutCubic
      }

      // A page is laid out at the width the card is headed for, which uncovers
      // it from the middle.
      Loader {
        id: current
        width: layout.width + menu.targetW - menu.contentWidth
        x: Math.round((layout.width - width) / 2)
        active: menu.visible
        sourceComponent: menu[menu.tab + "Page"]
      }
    }
  }

  // Where in the page this is, out in the padding.
  Rectangle {
    visible: view.interactive
    anchors.right: parent.right
    anchors.rightMargin: -Style.space(15)
    y: view.y + view.visibleArea.yPosition * view.height
    width: Style.space(4); height: view.visibleArea.heightRatio * view.height
    radius: width / 2
    color: Util.alpha(Commons.Color.popups.text, 0.35)
  }

  component TabButtons: Buttons {
    property var names: []
    options: names.map(value => ({ value, label: menu.strings.t("tab." + value) }))
    value: menu.tab
    onChanged: name => menu.goTo(name)
  }

  // ---- Pages ---------------------------------------------------------------

  readonly property Component schedulePage: ScheduleTab {
    strings: menu.strings
    feed: menu.feed
    board: menu.director.board
    shownId: menu.director.shown && menu.director.game ? menu.director.game.id : ""
    onPicked: id => { if (menu.director.select(id)) menu.dismissed() }
  }

  readonly property Component playoffsPage: PlayoffsTab {
    strings: menu.strings
    feed: menu.feed
    playoffs: menu.service.playoffsDemo ? Demo.playoffs() : menu.feed.playoffs
    Timer {
      interval: 5 * 60000
      repeat: true
      triggeredOnStart: true
      running: true
      onTriggered: menu.feed.freshenPlayoffs()
    }
  }

  readonly property Component scorebugPage: ScorebugTab {
    strings: menu.strings
    feed: menu.feed
    page: view
    maxScale: menu.service.window.maxScale
    onChanged: values => menu.service.saveSettings(values)
    onSizing: scale => menu.service.window.previewSize(scale)
    onSized: menu.service.window.endPreview()
  }

  readonly property Component settingsPage: SettingsTab {
    strings: menu.strings
    feed: menu.feed
    onChanged: values => menu.service.saveSettings(values)
  }
}
