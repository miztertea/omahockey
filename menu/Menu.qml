import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../lib"
import "../lib/Settings.js" as Settings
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

  readonly property var views: ["schedule", "calendar", "standings", "playoffs", "radio"]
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
      : feed.following ? "schedule" : "teams"
    if (next === page) return
    page = next
    if (inSettings) lastSetting = next
    view.contentY = 0
    arriving.restart()
  }

  focusTarget: layout
  padding: Style.spacing.popupPadding + Style.space(10)

  // The settings' own pages, down the side.
  readonly property real sideW: inSettings ? Style.space(160) + layout.spacing : 0
  // The views never scroll: what's too tall for the screen is drawn smaller, and
  // the standings take what room there is. At 1 they're 1050 by 640.
  readonly property real sidesW: 2 * padding + Border.left(borderSpec) + Border.right(borderSpec)
  readonly property real room: fittedContentHeight(Infinity) - verticalContentInset - aboveView
  readonly property real tableGrow: Util.clamp(Math.min(fittedContentWidth(Infinity) / Style.space(1050),
    room / Style.space(640)), 1, 1.4)
  readonly property real fullW: fittedContentWidth(Style.space(inSettings ? 700
    : page === "standings" ? 1050 * tableGrow : page === "playoffs" ? bracketW : 1050)) - sidesW - sideW
  // The bracket is as wide as it's of use for its height.
  readonly property real bracketW: Util.clamp((room / 0.62 + sidesW) / Style.space(1), 1050, 1560)
  readonly property real shrink: inSettings ? 1 : Math.min(1, room / Math.max(1, current.implicitHeight))
  // But never too narrow for the tabs.
  readonly property real tabsW: viewButtons.width + settingsButton.width + layout.spacing
  readonly property int targetW: Math.round(Math.max(fullW * shrink + sideW, tabsW) + sidesW)
  contentWidth: targetW
  // Along with the panel's own height, which moves the same way.
  Behavior on contentWidth { enabled: menu.heightLive; EaseOut {} }
  contentHeight: fittedContentHeight(aboveView + Math.max(view.contentHeight, inSettings ? pageButtons.height : 0))
  readonly property real aboveView: header.height + layout.spacing

  // A page can be dressed as a team, down to the card itself.
  readonly property var skin: current.item?.skin ?? null
  readonly property color accent: current.item?.accent ?? Commons.Color.accent
  Skin {
    parent: layout.parent
    anchors { fill: parent; margins: -menu.padding }
    kit: menu.skin
  }

  Column {
    id: layout
    anchors.fill: parent
    spacing: Style.space(20)
    // Escape is for the page first, if it has something open.
    Keys.onPressed: event => {
      event.accepted = !!current.item?.press?.(event)
      if (event.accepted || event.key !== Qt.Key_Escape) return
      event.accepted = true
      menu.dismissed()
    }

    // Everybody's scores, for as long as somebody is looking.
    Binding {
      target: menu.feed; property: "browsing"
      value: menu.open && ["schedule", "calendar", "radio"].includes(menu.page)
    }
    Binding {
      target: menu.service; property: "eyed"
      value: menu.open && menu.page === "radio" ? current.item?.eyed ?? "" : ""
    }

    // What there is to see on the left, the settings off to the right.
    Item {
      id: header
      width: parent.width; height: viewButtons.height
      TabButtons { id: viewButtons; names: menu.views }
      TabButtons { id: settingsButton; anchors.right: parent.right; names: ["settings"] }
    }
    Item {
      id: body
      width: parent.width; height: parent.height - menu.aboveView
      PageButtons {
        id: pageButtons
        visible: menu.inSettings
        width: Style.space(160)
        pages: menu.named(menu.settings)
        value: menu.page
        onPicked: name => menu.goTo(name)
      }
      // Scrolls on a screen too short for it.
      Flickable {
        id: view
        x: menu.sideW
        // Room for the switches' hover ring, which would be cut off.
        readonly property real ring: Style.space(8)
        width: parent.width - x + ring; height: parent.height
        contentHeight: Math.floor(current.implicitHeight * menu.shrink)
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        // Switching something off can leave it scrolled past its new end.
        onContentHeightChanged: Util.clampContentY(view, contentY)
        WheelScroll { flickable: view }
        // Out in the padding.
        ScrollBar.vertical: ScrollMark {
          parent: layout.parent
          x: layout.width + Style.space(7); y: body.y
          thickness: Style.space(4); height: view.height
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
          width: menu.fullW
          scale: menu.shrink
          transformOrigin: Item.TopLeft
          x: Math.round((layout.width - menu.sideW - width * scale) * menu.growOrigin.x / menu.contentWidth)
          active: menu.visible
          sourceComponent: menu[menu.page + "Page"]
        }
      }
    }
  }

  component TabButtons: Segments {
    height: Style.space(38)
    property var names: []
    options: menu.named(names)
    accent: menu.accent
    value: menu.inSettings ? "settings" : menu.page
    onPicked: name => menu.goTo(name)
  }
  function named(pages) {
    return pages.map(value => ({ value, label: strings.t("tab." + value), icon: Settings.PAGE_ICONS[value] }))
  }

  // ---- Pages ---------------------------------------------------------------

  readonly property Component schedulePage: ScheduleTab {
    strings: menu.strings
    feed: menu.feed
    board: menu.director.board
    shownId: menu.director.shown ? menu.director.game?.id ?? "" : ""
    onPicked: id => menu.show(id)
    onRung: id => menu.service.ring(id)
    onCalendarAsked: menu.goTo("calendar")
  }
  readonly property Component calendarPage: CalendarTab {
    strings: menu.strings
    feed: menu.feed
    shownId: menu.director.shown ? menu.director.game?.id ?? "" : ""
    onPicked: id => menu.show(id)
    onRung: id => menu.service.ring(id)
  }
  function show(id) { if (director.select(id)) dismissed() }

  readonly property Component standingsPage: StandingsTab {
    grow: menu.tableGrow
    strings: menu.strings
    feed: menu.feed
    KeepFresh {}
  }

  readonly property Component playoffsPage: PlayoffsTab {
    strings: menu.strings
    feed: menu.feed
    room: menu.room
    onOpened: id => { menu.director.lookBack(id, true); menu.dismissed() }
    KeepFresh {}
  }

  readonly property Component radioPage: RadioTab {
    strings: menu.strings
    feed: menu.feed
    radio: menu.service.radio
    onAir: menu.service.onAir
    levels: menu.service.levels
    room: menu.room
    onPicked: id => menu.show(id)
    onRung: id => menu.service.ring(id)
    onListened: (id, side) => menu.service.listen(id, side)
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
    words: menu.service.words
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
