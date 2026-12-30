import QtQuick
import QtQuick.Controls
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../lib"
import "../lib/Roam.js" as Roam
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
  readonly property var settings: ["teams", "scorebug", "bar", "notifications", "general", "about"]
  property string page: "schedule"
  property string lastSetting: "teams"
  readonly property bool inSettings: settings.includes(page)
  readonly property var keyed: views.concat("settings")     // by a number key, from 1
  property string section: ""           // the part of the bar it opens from
  property bool pinned: false
  signal dismissed()                    // done with, if it isn't pinned
  signal closeAsked()
  signal pinToggled()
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

  // Pinned, it leaves the rest of the screen, and the keyboard, to the apps. But
  // not while a keybinding is waiting for some keys.
  readonly property Item catcher: current.item?.catcher ?? null
  yielding: pinned && !catcher
  WlrLayershell.layer: pinned && feed.config.fullscreen !== "over" ? WlrLayer.Top : WlrLayer.Overlay
  focusTarget: catcher ?? layout
  padding: Style.spacing.popupPadding + Style.space(10)

  // The settings' own pages, down the side.
  readonly property real sideW: inSettings ? Style.space(160) + layout.spacing : 0
  // The views never scroll: what's too tall for the screen is drawn smaller, and
  // the standings take what room there is. At 1 they're 1050 by 640.
  readonly property real sidesW: 2 * padding + Border.left(borderSpec) + Border.right(borderSpec)
  readonly property real room: fittedContentHeight(Infinity) - verticalContentInset - aboveView
  readonly property real tableGrow: Util.clamp(Math.min(fittedContentWidth(Infinity) / Style.space(1050),
    room / Style.space(640)), 1, 1.4)
  readonly property real fullW: fittedContentWidth(Style.space(page === "standings" ? 1050 * tableGrow
    : page === "playoffs" ? bracketW : 1050)) - sidesW - sideW
  // The bracket is as wide as it's of use for its height.
  readonly property real bracketW: Util.clamp((room / 0.62 + sidesW) / Style.space(1), 1050, 1560)
  readonly property real shrink: inSettings ? 1 : Math.min(1, room / Math.max(1, current.implicitHeight))
  // But never too narrow for the tabs.
  readonly property real tabsW: viewButtons.width + corner.width + layout.spacing
  readonly property int targetW: Math.round(Math.max(fullW * shrink + sideW, tabsW) + sidesW)
  contentWidth: targetW
  // Along with the panel's own height, which moves the same way.
  Behavior on contentWidth { enabled: menu.heightLive; EaseOut {} }
  contentHeight: fittedContentHeight(aboveView + Math.max(view.contentHeight, inSettings ? side.height : 0))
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
    // Left to right in every language, for as long as the words are only in English.
    LayoutMirroring.enabled: false
    LayoutMirroring.childrenInherit: true
    // The page goes first: Escape closes what it has open, and it can have a use
    // for the arrows.
    Keys.onPressed: event => {
      const view = menu.keyed[Number(event.text) - 1]
      event.accepted = true
      if (current.item?.press?.(event)) return
      if (event.key === Qt.Key_Escape) menu.dismissed()
      else if (view) { layout.forceActiveFocus(); menu.goTo(view) }
      else event.accepted = menu.roam(event)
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

    // Off the bar once it's been dragged.
    Binding {
      target: mover.card; property: "x"; when: !mover.docked
      value: mover.xIn(menu.edge("left"), menu.edge("right"))
    }
    Binding {
      target: mover.card; property: "y"; when: !mover.docked
      value: mover.yIn(menu.edge("top"), menu.edge("bottom"))
    }

    // What there is to see on the left, the settings off to the right.
    Item {
      id: header
      width: parent.width; height: viewButtons.height
      Mover {
        id: mover
        anchors.fill: parent
        card: layout.parent.parent
        margin: layout.spacing
        home: menu.cardOrigin
        saved: menu.feed.config.menuAt
        areaW: menu.screenW; areaH: menu.screenH
        onPlaced: at => menu.service.saveSettings({ menuAt: at })
      }
      TabButtons { id: viewButtons; anchors.left: parent.left; names: menu.views }
      Row {
        id: corner
        anchors.right: parent.right
        spacing: Style.space(6)
        TabButtons { names: ["settings"] }
        CornerButton {
          iconText: menu.pinned ? "\u{F0403}" : "\u{F0931}"
          tooltipText: menu.strings.t(menu.pinned ? "button.unpin" : "button.pin")
          foreground: menu.pinned ? menu.accent : Commons.Color.popups.text
          onClicked: menu.pinToggled()
        }
        CornerButton {
          iconText: "\u{F0156}"
          tooltipText: menu.strings.t("button.close")
          onClicked: menu.closeAsked()
        }
      }
    }
    Item {
      id: body
      width: parent.width; height: parent.height - menu.aboveView
      Column {
        id: side
        visible: menu.inSettings
        enabled: menu.open                // nothing is held any longer once it's closed
        width: Style.space(160)
        spacing: Style.space(20)
        PageButtons {
          width: parent.width
          pages: menu.named(menu.settings)
          value: menu.page
          onPicked: name => menu.goTo(name)
        }
        ResetButtons {
          width: parent.width
          strings: menu.strings; config: menu.feed.config
          page: menu.inSettings ? menu.page : "general"
          section: menu.section
          onChanged: values => menu.service.saveSettings(values)
          onMoved: section => menu.moved(section)
        }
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
        // What the Tab key goes to comes into view.
        readonly property Item focused: Window.activeFocusItem
        onFocusedChanged: {
          let item = focused
          while (item && item !== contentItem) item = item.parent
          if (!item || !focused.height) return
          const top = focused.mapToItem(contentItem, 0, 0).y - ring, bottom = top + focused.height + 2 * ring
          if (top < contentY) Util.clampContentY(view, top)
          else if (bottom > contentY + height) Util.clampContentY(view, bottom - height)
        }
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
          x: Math.round((layout.width - menu.sideW - width * scale)
            * (mover.docked ? menu.growOrigin.x / menu.contentWidth : 0))
          active: menu.visible
          sourceComponent: menu[menu.page + "Page"]
        }
      }
    }
  }

  // The arrows go to what's next to it, of all that Tab gets to in turn.
  function roam(event) {
    const key = Roam.arrow(event)
    const way = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[key]
    return !!way && Roam.go(layout, way)
  }

  // How far to stay from that side of the screen.
  function edge(side) { return side === barPos ? barThickness + gap : margin }

  component CornerButton: SmallButton {
    anchors.verticalCenter: parent.verticalCenter
    fontSize: Style.font.icon
    size: Style.space(26)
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
    return pages.map(value => ({ value, label: strings.t("tab." + value), icon: Settings.PAGE_ICONS[value],
      key: String(keyed.indexOf(value) + 1 || "") }))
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
    onTeamsAsked: menu.goTo("teams")
  }
  readonly property Component calendarPage: CalendarTab {
    strings: menu.strings
    feed: menu.feed
    shownId: menu.director.shown ? menu.director.game?.id ?? "" : ""
    onPicked: id => menu.show(id)
    onRung: id => menu.service.ring(id)
  }
  function show(id) { if (director.select(id, true)) dismissed() }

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
    onPlacing: x => menu.service.window.previewPlace(x)
    onSettled: menu.service.window.endPreview()
    demoing: menu.director.demoing
    // Out of the way, to see it.
    onDemo: name => { menu.director.demo(name); if (name !== "off") menu.dismissed() }
  }

  readonly property Component notificationsPage: NotificationsTab {
    words: menu.service.words; hooks: menu.service.hooks
    scroller: view
    strings: menu.strings
    feed: menu.feed
    onChanged: values => menu.service.saveSettings(values)
  }

  readonly property Component generalPage: GeneralTab {
    strings: menu.strings
    feed: menu.feed
    taken: menu.service.hotkeys.taken
    scroller: view
    onChanged: values => menu.service.saveSettings(values)
    onLeaving: menu.dismissed()
  }

  readonly property Component aboutPage: AboutTab {
    strings: menu.strings
    feed: menu.feed
    onLeaving: menu.dismissed()
  }

  readonly property Component barPage: BarTab {
    strings: menu.strings
    feed: menu.feed
    scroller: view
    vertical: menu.bar?.vertical ?? false
    section: menu.section
    onChanged: values => menu.service.saveSettings(values)
    onMoved: section => menu.moved(section)
  }
}
