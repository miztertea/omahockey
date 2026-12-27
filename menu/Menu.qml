import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../lib"
import "../lib/Demo.js" as Demo
import "controls"
import "settings"

// The menu under the bar widget, in Omarchy's colors and text size: what there
// is to see about the league, and on pages of their own, the settings.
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

  readonly property var views: ["schedule", "standings", "playoffs"]
  readonly property var settings: ["teams", "scorebug", "bar", "notifications", "hotkeys", "general"]
  property string page: "schedule"
  property string lastSetting: "teams"
  readonly property bool inSettings: settings.includes(page)
  property string section: ""           // the part of the bar it opens from
  signal dismissed()
  signal moved(string section)

  // A page, "settings" for the last one of those, or "" for what's likely
  // wanted.
  function goTo(name) {
    const next = name === "settings" ? lastSetting
      : views.concat(settings).includes(name) ? name
      : feed.config.teams.length ? "schedule" : "teams"
    if (next === page) return
    page = next
    if (inSettings) lastSetting = next
    view.contentY = 0
    arriving.restart()
  }

  onOpenChanged: if (!open) service.playoffsDemo = false
  focusTarget: layout
  padding: Style.spacing.popupPadding + Style.space(10)

  readonly property int targetW: fittedContentWidth(Style.space(["standings", "playoffs"].includes(page) ? 1050 : 490))
  contentWidth: targetW
  // Along with the panel's own height, which moves the same way.
  Behavior on contentWidth { enabled: menu.heightLive; EaseOut {} }
  contentHeight: fittedContentHeight(aboveView + view.contentHeight)
  readonly property real aboveView: header.height + layout.spacing
    + (inSettings ? subTabs.height + layout.spacing : 0)

  Column {
    id: layout
    anchors.fill: parent
    spacing: Style.space(20)
    Keys.onEscapePressed: menu.dismissed()

    // What there is to see on the left, the settings off to the right.
    Item {
      id: header
      width: parent.width; height: viewButtons.height
      TabButtons { id: viewButtons; names: menu.views }
      TabButtons { anchors.right: parent.right; names: ["settings"] }
    }
    // The settings' own pages.
    Item {
      id: subTabs
      visible: menu.inSettings
      width: parent.width; height: words.height
      Divider { anchors.bottom: parent.bottom }
      Segments {
        id: words
        line: true
        options: menu.named(menu.settings)
        value: menu.page
        onPicked: name => menu.goTo(name)
      }
    }

    // Scrolls on a screen too short for it.
    Flickable {
      id: view
      // Room for the switches' hover ring, which would be cut off.
      readonly property real ring: Style.space(8)
      width: parent.width + ring; height: parent.height - menu.aboveView
      contentHeight: current.item ? current.item.implicitHeight : 0
      clip: true
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds
      // Switching something off can leave it scrolled past its new end.
      onContentHeightChanged: Util.clampContentY(view, contentY)
      WheelScroll { flickable: view }
      // Out in the padding.
      ScrollBar.vertical: ScrollMark {
        parent: layout.parent
        x: layout.width + Style.space(11); y: view.y
        width: Style.space(4); height: view.height
        color: Util.alpha(Commons.Color.popups.text, 0.35)
      }

      NumberAnimation {
        id: arriving
        target: view; property: "opacity"; from: 0.3; to: 1
        duration: Style.duration(180); easing.type: Easing.OutCubic
      }

      // A page is laid out at the width the card is headed for, which uncovers
      // it from the side of the icon.
      Loader {
        id: current
        width: layout.width + menu.targetW - menu.contentWidth
        x: Math.round((layout.width - width) * menu.growOrigin.x / menu.contentWidth)
        active: menu.visible
        sourceComponent: menu[menu.page + "Page"]
      }
    }
  }

  component TabButtons: Segments {
    property var names: []
    options: menu.named(names)
    value: menu.inSettings ? "settings" : menu.page
    onPicked: name => menu.goTo(name)
  }
  function named(pages) { return pages.map(value => ({ value, label: strings.t("tab." + value) })) }

  // ---- Pages ---------------------------------------------------------------

  readonly property Component schedulePage: ScheduleTab {
    strings: menu.strings
    feed: menu.feed
    board: menu.director.board
    shownId: menu.director.shown ? menu.director.game?.id ?? "" : ""
    onPicked: id => { if (menu.director.select(id)) menu.dismissed() }
  }

  readonly property Component standingsPage: StandingsTab {
    strings: menu.strings
    feed: menu.feed
    KeepFresh {}
  }

  readonly property Component playoffsPage: PlayoffsTab {
    strings: menu.strings
    feed: menu.feed
    playoffs: menu.service.playoffsDemo ? Demo.playoffs() : menu.feed.playoffs
    KeepFresh {}
  }

  component KeepFresh: Timer {
    interval: 5 * 60000
    repeat: true
    triggeredOnStart: true
    running: true
    onTriggered: menu.feed.freshenStandings()
  }

  readonly property Component teamsPage: TeamsTab {
    strings: menu.strings
    feed: menu.feed
    onChanged: values => menu.service.saveSettings(values)
  }

  readonly property Component scorebugPage: ScorebugTab {
    strings: menu.strings
    feed: menu.feed
    scroller: view
    maxScale: menu.service.window.maxScale
    onChanged: values => menu.service.saveSettings(values)
    onSizing: scale => menu.service.window.previewSize(scale)
    onSized: menu.service.window.endPreview()
    demoing: menu.director.demoing
    // Out of the way, to see it.
    onDemo: name => { menu.director.demo(name); if (name !== "off") menu.dismissed() }
  }

  readonly property Component notificationsPage: NotificationsTab {
    strings: menu.strings
    feed: menu.feed
    onChanged: values => menu.service.saveSettings(values)
  }

  readonly property Component hotkeysPage: HotkeysTab {
    strings: menu.strings
    feed: menu.feed
    taken: menu.service.hotkeys.taken
    onChanged: values => menu.service.saveSettings(values)
  }

  readonly property Component generalPage: GeneralTab {
    strings: menu.strings
    feed: menu.feed
    onChanged: values => menu.service.saveSettings(values)
    onLeaving: menu.dismissed()
  }

  readonly property Component barPage: BarTab {
    strings: menu.strings
    feed: menu.feed
    vertical: menu.bar?.vertical ?? false
    section: menu.section
    onChanged: values => menu.service.saveSettings(values)
    onMoved: section => menu.moved(section)
  }
}
