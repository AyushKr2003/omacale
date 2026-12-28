import QtQuick
import QtQuick.Layouts
import "SettingsModel.js" as Model
import "../.."

// Omacale settings, modelled on Caelestia's Nexus: a navigation pane with
// search on the left, pages on the right inside a rounded inner frame that is
// drawn by the same blob shader as the shell (so the pop-out button melts
// into the frame). Used both as a floating drawer and as a real window.
Item {
  id: root

  property bool isWindow: false
  property bool active: true
  property real screenWidth: 1920
  property real screenHeight: 1080
  property string version: ""
  signal closeRequested()
  signal popOutRequested()
  // A page wants a file (Omacale's own FileDialog, opened by ScreenScope);
  // `pick` gets the chosen path.
  signal fileRequested(string title, var filters, var pick)
  signal folderRequested(string title, var pick)
  // A page opens a picker ("wallpaper" / "theme"), which Bar.openWallpapers/openThemes route.
  signal pickerRequested(string kind)

  // ------------------------------------------------------------- state
  property string pageId: "style"
  property var stack: []
  property string taskbarGroup: "" // Empty = individual pins; otherwise the group to edit.
  property var selectedApp: null   // Apps › All apps › <app>
  property string selectedPlugin: ""  // Plugins › <plugin id>
  readonly property string search: searchField.text.trim().toLowerCase()
  readonly property string viewId: search ? "__search" : (stack.length ? stack[stack.length - 1] : pageId)

  // Any page by its id; a sub-page opens under the page it hangs from, so
  // Back leads there.
  function go(id) {
    const at = Model.pathTo(id)
    openAt([at.page].concat(at.stack))
  }
  // The page and its stack change one after the other: one turn, not two.
  property bool turning: false
  function push(id) { stack = stack.concat([id]) }
  function back() { if (stack.length) stack = stack.slice(0, -1) }
  function openPage(id) { go(id) }
  // Opens a page by the pages leading to it from its top-level page (a search
  // header's part, RowCrumb), scrolled to `section` if one is given. The
  // search is cleared last, so the view changes once, from the results.
  // Opened from the keyboard, the cursor lands on the first setting there
  // (SettingsPage.reveal).
  property string revealSection: ""
  property bool revealKeys: false
  function openAt(ids, section, byKey) {
    if (!ids || !ids.length) return
    revealSection = section || ""
    revealKeys = !!byKey && !!navCursor
    // Let go of the header part being destroyed, or the cursor would put
    // itself back wherever is nearest to it.
    if (revealKeys) navCursor.clear()
    turning = true
    stack = ids.slice(1)
    pageId = ids[0]
    searchField.text = ""
    turning = false
    pagesArea.turn()
  }
  // Down or Enter in the search box: the cursor on the first result's
  // setting, not on its header nor in the page list beside it.
  function toResults() {
    root.forceActiveFocus()
    if (!navCursor) return
    if (viewId === "__search") { Qt.callLater(pageView.focusFirstResult); return }
    // Nothing searched: onto the open page in the list below. start() would
    // land on the field just left, the topmost stop.
    if (navCursor.cursor) return
    const ts = navCursor.stops().filter(t => navCursor.under(t, [navFlick]))
    if (ts.length) navCursor.setCursor(ts.find(t => t.parent.current) || ts[0])
  }

  // Which screen the settings are for ("" is all of them, MonitorTarget).
  // What a screen can have of its own is on one page, which picking it opens.
  property string targetScreen: ""
  function chooseScreen(name) {
    if (name) go("displayShell")
    targetScreen = name
  }
  onViewIdChanged: if (viewId !== "displayShell") targetScreen = ""

  // The dialog a page has open (common/DialogRowButton.qml), and the view it
  // opens over.
  property Item dialog: null
  readonly property Item dialogHost: pageView.viewport

  // Dropdown menu host (RowSelect asks for it).
  property Item menuOwner: null
  property Item menuAnchor: null
  property var menuOptions: []
  property string menuValue: ""
  property var menuPick: null
  function openMenu(owner, anchor, options, value, pick) {
    if (menuOwner === owner) { closeMenu(); return }
    menuOwner = owner; menuAnchor = anchor; menuOptions = options; menuValue = value; menuPick = pick
  }
  function closeMenu() { menuOwner = null }

  // Caelestia Nexus.qml: the nav pane is a third of the panel, up to 600.
  readonly property int navWidth: Math.min(Tk.sizes.nexusMaxNavWidth, Math.round(width / 3))
  readonly property int frameSide: Tk.padding.medium
  readonly property real holeX: navWidth + Tk.padding.large * 2
  // Caelestia Nexus.qml: height is the screen's times heightMult, width
  // that times the 16:9 ratio. Kept clear of the bar on a
  // screen too narrow for 16:9 (portrait).
  implicitHeight: Math.round(screenHeight * Tk.sizes.nexusHeightMult)
  implicitWidth: Math.min(Math.round(implicitHeight * Tk.sizes.nexusRatio), screenWidth - (Tk.barVertical ? Tk.barZone : Tk.edgeGap) - Tk.px(80))

  // Keys (ScreenScope's drawer cursor): set by the drawer; the pop-out window
  // has none. Escape stays Settings' own, below. / searches, Backspace goes
  // back a page.
  property var keyHook: null
  // That drawer's keyboard cursor (NavCursor), to place it from Settings.
  // Not `nav`: that is the page list's id, which would win over it.
  property var navCursor: null
  readonly property var navRoots: dialog ? [dialog.panel] : [root]
  function focusSearch() { searchField.forceActiveFocus() }
  // The field starts focused, so keep both shortcuts there until typing starts.
  function handleShortcut(e) {
    if (dialog) return
    if (e.text === "/") focusSearch()
    else if (e.key === Qt.Key_Backspace) back()
    else return
    e.accepted = true
  }
  Keys.onPressed: e => {
    if (e.key === Qt.Key_Escape) return
    root.handleShortcut(e)
    if (!e.accepted && root.keyHook) root.keyHook(e)
  }

  Keys.onEscapePressed: {
    if (menuOwner) closeMenu()
    else if (dialog) dialog.open = false
    else if (searchField.text) searchField.text = ""
    else if (stack.length) back()
    else closeRequested()
  }

  // -------------------------------------------------- inner blob frame
  Rectangle { id: outerMask; anchors.fill: parent; radius: root.isWindow ? 0 : Tk.rounding.extraLarge; visible: false; layer.enabled: true }
  Item {
    anchors.fill: parent
    layer.enabled: true
    layer.effect: ShaderMaskEffect { maskItem: outerMask }
    // Caelestia nexus/Nexus.qml: a BlobGroup (smoothing rounding.medium)
    // with the frame (rounding.large) and the window button's tab
    // (rounding.medium), whose corners in the frame square up by themselves.
    // The frame is surfaceContainerLow (blobColour); the page is the hole,
    // showing the panel's own m3surface underneath -- the drawer's rect, or
    // the window's colour.
    BlobSurface {
      anchors.fill: parent
      color: Colours.m3surfaceContainerLow
      smoothing: Tk.rounding.medium
      frameRadius: Tk.rounding.large
      radius: Tk.rounding.medium
      hole: Qt.rect(root.holeX, root.frameSide, root.width - root.holeX - root.frameSide, root.height - root.frameSide * 2)
      rects: [[winBtnRect.x, winBtnRect.y, winBtnRect.width, winBtnRect.height]]
    }
  }

  // Pop-out / close button, sitting in a tab of the frame.
  Item {
    id: winBtnRect
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: root.isWindow ? 0 : Tk.padding.extraSmall
    width: winBtn.implicitWidth + (root.isWindow ? Tk.padding.extraSmall : Tk.padding.small) * 2
    height: winBtn.implicitHeight + (root.isWindow ? Tk.padding.extraSmall : Tk.padding.small)
  }
  Item {
    id: winBtn
    anchors.centerIn: winBtnRect
    // A Text IconButton: padding.extraSmall / 2 all round, square and even.
    implicitWidth: implicitHeight
    implicitHeight: { const h = winIcon.implicitHeight + Tk.padding.extraSmall; return h % 2 ? h + 1 : h }
    MIcon {
      id: winIcon
      anchors.centerIn: parent
      text: root.isWindow ? "close" : "pip"
      size: Tk.iconSize.medium
      color: winMouse.containsMouse ? (root.isWindow ? Colours.m3error : Colours.m3primary) : Colours.m3onSurfaceVariant
      scale: winMouse.pressed ? 0.8 : 1
      renderType: Text.QtRendering
      Behavior on scale { Anim {} }
    }
    MouseArea {
      id: winMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.isWindow ? root.closeRequested() : root.popOutRequested()
    }
  }

  // ------------------------------------------------------ navigation
  ColumnLayout {
    id: nav
    x: Tk.padding.large
    y: Tk.padding.large
    width: root.navWidth
    height: root.height - Tk.padding.large * 2
    spacing: Tk.spacing.large

    // Search
    Rectangle {
      Layout.fillWidth: true
      implicitHeight: searchField.implicitHeight + Tk.padding.large * 2
      radius: height / 2
      color: Colours.m3surfaceContainerLowest
      border.width: 1
      border.color: Colours.m3outlineVariant
      // Caelestia SearchBar: the field is one big hover/press target.
      StateLayer {
        cursorShape: Qt.IBeamCursor
        disabled: searchField.activeFocus
        onClicked: root.focusSearch()
      }
      MIcon {
        id: sIcon
        anchors.left: parent.left
        anchors.leftMargin: Tk.padding.largeIncreased
        anchors.verticalCenter: parent.verticalCenter
        text: "search"
        size: Tk.iconSize.medium
        color: Colours.m3onSurfaceVariant
      }
      MTextField {
        id: searchField
        // Claim the initial focus inside the loader, including a drawer
        // reopened while it is still closing. Leave later focus moves alone.
        focus: root.active
        anchors.left: sIcon.right
        anchors.leftMargin: Tk.spacing.medium
        anchors.right: clearBtn.left
        anchors.rightMargin: Tk.spacing.medium
        anchors.verticalCenter: parent.verticalCenter
        font.pointSize: Tk.body.large
        clip: true
        Keys.onPressed: e => { if (!text) root.handleShortcut(e) }
        // Down or Enter leaves the field for the results.
        Keys.onDownPressed: root.toResults()
        Keys.onReturnPressed: root.toResults()
        Keys.onEnterPressed: root.toResults()
        MText {
          anchors.verticalCenter: parent.verticalCenter
          text: "Search settings"
          color: Colours.m3onSurfaceVariant
          font.pointSize: Tk.body.large
          opacity: searchField.text ? 0 : 1
          Behavior on opacity { Anim { type: "effects" } }
        }
      }
      IconButton {
        id: clearBtn
        anchors.right: parent.right
        anchors.rightMargin: Tk.padding.medium
        anchors.verticalCenter: parent.verticalCenter
        type: "text"
        icon: "clear"
        padding: Tk.padding.extraSmall
        opacity: searchField.text ? 1 : 0
        enabled: searchField.text !== ""
        Behavior on opacity { Anim { type: "effects" } }
        onClicked: searchField.text = ""
      }
    }

    MonitorTarget { Layout.fillWidth: true; settings: root }

    // Pages (Caelestia navpane/NavLocations.qml)
    FadeFlickable {
      id: navFlick
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.topMargin: -topMargin
      Layout.bottomMargin: -bottomMargin
      topMargin: Tk.padding.large
      bottomMargin: Tk.padding.large
      fadeSize: height * fadeAmount
      contentHeight: navCol.implicitHeight
      ColumnLayout {
        id: navCol
        width: navFlick.width
        spacing: Tk.spacing.extraSmall
        Repeater {
          model: Model.pages
          Rectangle {
            id: item
            required property var modelData
            required property int index
            readonly property bool current: !root.search && root.pageId === modelData.id
            readonly property bool catStart: index === 0 || Model.pages[index - 1].category !== modelData.category
            readonly property bool catEnd: index === Model.pages.length - 1 || Model.pages[index + 1].category !== modelData.category
            readonly property real r: st.pressed ? Tk.rounding.medium : current ? Tk.rounding.extraLargeIncreased : 0
            Layout.fillWidth: true
            Layout.topMargin: index !== 0 && catStart ? Tk.spacing.medium : 0
            implicitHeight: { const h = il.implicitHeight + Tk.padding.large * 2; return h % 2 ? h + 1 : h }
            color: current ? Colours.m3secondaryContainer : Colours.layer(Colours.palette.m3surfaceContainerHigh, 2)
            topLeftRadius: r || (catStart ? Tk.rounding.extraLarge : Tk.rounding.extraSmall)
            topRightRadius: topLeftRadius
            bottomLeftRadius: r || (catEnd ? Tk.rounding.extraLarge : Tk.rounding.extraSmall)
            bottomRightRadius: bottomLeftRadius
            Behavior on topLeftRadius { Anim { type: "effects" } }
            Behavior on bottomLeftRadius { Anim { type: "effects" } }
            Behavior on color { CAnim {} }

            StateLayer { id: st; onClicked: root.go(item.modelData.id) }
            RowLayout {
              id: il
              anchors.fill: parent
              anchors.margins: Tk.padding.large
              spacing: Tk.spacing.medium
              Rectangle {
                Layout.fillHeight: true
                Layout.topMargin: -1
                Layout.bottomMargin: -1
                implicitWidth: height
                radius: height / 2
                color: item.current ? Colours.m3primary : Colours.m3secondaryContainer
                Behavior on color { CAnim {} }
                MIcon {
                  anchors.centerIn: parent
                  anchors.verticalCenterOffset: 1
                  text: item.modelData.icon
                  size: Tk.iconSize.medium
                  weight: Font.Medium
                  grade: 25
                  fill: item.modelData.noFill ? 0 : 1
                  color: item.current ? Colours.m3onPrimary : Colours.m3onSecondaryContainer
                }
              }
              ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                MText { Layout.fillWidth: true; text: item.modelData.label; font.pointSize: Tk.body.medium; elide: Text.ElideRight }
                MText { Layout.fillWidth: true; text: item.modelData.description; color: Colours.m3onSurfaceVariant; font.pointSize: Tk.label.small; elide: Text.ElideRight }
              }
              Rectangle {
                visible: item.modelData.id === "updates" && UpdateService.available
                implicitWidth: Tk.px(8)
                implicitHeight: implicitWidth
                radius: width / 2
                color: Colours.m3primary
              }
            }
          }
        }
      }
    }
  }

  // ------------------------------------------------------------- pages
  Item {
    id: pagesArea
    // Caelestia Pages: navPane margin + padding.extraLarge past the nav pane.
    x: root.holeX + Tk.padding.extraLarge
    y: Tk.padding.extraLarge
    // The fork measures the right margin from the window, not from the frame
    // the page sits in, which left it narrower than the left one.
    width: root.width - x - Tk.padding.extraLarge - root.frameSide
    height: root.height - Tk.padding.extraLarge * 2

    property string shownId: ""
    readonly property var shownView: shownId === "__search"
      ? { id: shownId, label: "Search results", rows: Model.searchRows(root.search, k => Config.get(k)) }
      : Model.pageById(shownId)
    property bool shownSub: false
    property int depth: 0
    property int lastIdx: 0
    property string lastPageId: ""

    Item {
      id: container
      width: parent.width
      height: parent.height
      SettingsPage {
        id: pageView
        anchors.fill: parent
        page: pagesArea.shownView
        isSub: pagesArea.shownSub
        settings: root
      }
    }

    function show() {
      shownId = root.viewId
      shownSub = root.stack.length > 0 && root.viewId !== "__search"
    }
    Component.onCompleted: { show(); lastPageId = root.pageId; turnedTo = root.viewId; depth = root.stack.length }

    property string turnedTo: ""
    function turn() {
      if (root.turning || root.viewId === turnedTo) return
      const searching = root.viewId === "__search" || turnedTo === "__search"
      turnedTo = root.viewId
      const newDepth = root.stack.length
      // Sideways only within one page (into or out of its sub-pages); a
      // different top-level page always moves vertically (Caelestia Pages).
      const samePage = root.pageId === lastPageId
      lastPageId = root.pageId
      const horizontal = samePage && newDepth !== depth
      swap.dirX = horizontal ? (newDepth > depth ? 1 : -1) * Tk.padding.extraExtraLarge * 2 : 0
      // Caelestia Pages: a new page rises from below when it is further
      // down the nav list, and drops from above when it is further up.
      const idx = Model.pages.findIndex(p => p.id === root.pageId)
      swap.dirY = horizontal ? 0 : Tk.padding.extraLarge * (idx >= lastIdx ? 1 : -1)
      lastIdx = idx
      depth = newDepth
      root.closeMenu()
      if (root.dialog) root.dialog.open = false
      // Typing or clearing the field can interrupt a page transition. Never
      // leave results queued behind a fade or ignore input while it runs.
      if (searching) {
        swap.stop()
        container.opacity = 1
        container.x = container.y = 0
        show()
      } else swap.restart()
    }

    Connections {
      target: root
      function onViewIdChanged() { pagesArea.turn() }
    }
    SequentialAnimation {
      id: swap
      property real dirX
      property real dirY
      Anim { target: container; property: "opacity"; to: 0; type: "effects" }
      ScriptAction { script: pagesArea.show() }
      PropertyAction { target: container; property: "x"; value: swap.dirX }
      PropertyAction { target: container; property: "y"; value: swap.dirY }
      ParallelAnimation {
        Anim { target: container; property: "opacity"; to: 1; type: "slowEffects" }
        Anim { target: container; properties: "x,y"; to: 0; type: "slowEffects" }
      }
    }
  }

  // ------------------------------------------------------ dropdown menu
  // Caelestia components/controls/Menu.qml: right-aligned under the split
  // button's chevron, it grows from 10% height while fading in.
  MouseArea {
    anchors.fill: parent
    enabled: menu.open
    hoverEnabled: menu.open
    onClicked: root.closeMenu()
    onWheel: root.closeMenu()
  }
  Elevation {
    id: menu
    readonly property bool open: root.menuOwner !== null
    readonly property point anchorPos: root.menuAnchor ? root.menuAnchor.mapToItem(root, root.menuAnchor.width, root.menuAnchor.height) : Qt.point(0, 0)
    // A long list (a display's 16 sharp scales) is capped to the panel and
    // scrolls, and the menu is kept inside the panel; Caelestia's menus are
    // short enough never to need it.
    readonly property real room: root.height - Tk.padding.large * 2
    readonly property bool above: anchorPos.y + height + Tk.spacing.small > root.height - Tk.padding.large
    x: Math.max(Tk.padding.large, anchorPos.x - width)
    y: Math.max(Tk.padding.large, Math.min(root.height - Tk.padding.large - height,
      above ? anchorPos.y - (root.menuAnchor ? root.menuAnchor.height : 0) - height - Tk.spacing.small : anchorPos.y + Tk.spacing.small))
    implicitWidth: Math.max(Tk.px(200), menuCol.implicitWidth + Tk.padding.extraSmall * 2)
    implicitHeight: Math.min(room, menuCol.implicitHeight + Tk.padding.extraSmall * 2)
    width: implicitWidth
    height: implicitHeight
    // Open on the current choice.
    onOpenChanged: if (open) Qt.callLater(() => {
      const i = (root.menuOptions || []).findIndex(o => o.value === root.menuValue)
      const it = i >= 0 ? menuRep.itemAt(i) : null
      menuFlick.contentY = it ? Math.max(0, Math.min(menuFlick.contentHeight - menuFlick.height, it.y + it.height / 2 - menuFlick.height / 2)) : 0
    })
    radius: Tk.rounding.large
    level: 2
    opacity: open ? 1 : 0
    visible: opacity > 0
    layer.enabled: opacity < 1
    Behavior on opacity { Anim { type: "effects" } }
    transform: Scale {
      yScale: menu.open ? 1 : 0.1
      origin.y: menu.above ? menu.height : 0
      Behavior on yScale { Anim {} }
    }

    MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: e => e.accepted = true }
    Rectangle {
      anchors.fill: parent
      radius: parent.radius
      color: Colours.m3surfaceContainerLow
      Flickable {
        id: menuFlick
        anchors.fill: parent
        anchors.margins: Tk.padding.extraSmall
        clip: true
        contentWidth: width
        contentHeight: menuCol.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        ColumnLayout {
          id: menuCol
          width: menuFlick.width
          spacing: 0
          Repeater {
            id: menuRep
            model: root.menuOptions
            Rectangle {
              id: mi
              required property var modelData
              required property int index
              readonly property bool sel: modelData.value === root.menuValue
              Layout.fillWidth: true
              implicitWidth: miRow.implicitWidth + Tk.padding.medium * 2
              implicitHeight: miRow.implicitHeight + Tk.padding.medium * 2
              radius: sel ? Tk.rounding.medium : Tk.rounding.extraSmall
              topLeftRadius: index === 0 ? Tk.rounding.medium : radius
              topRightRadius: index === 0 ? Tk.rounding.medium : radius
              bottomLeftRadius: index === menuRep.count - 1 ? Tk.rounding.medium : radius
              bottomRightRadius: index === menuRep.count - 1 ? Tk.rounding.medium : radius
              color: Qt.alpha(Colours.m3tertiaryContainer, sel ? 1 : 0)
              Behavior on radius { Anim {} }
              StateLayer {
                color: mi.sel ? Colours.m3onTertiaryContainer : Colours.m3onSurface
                disabled: !menu.open
                onClicked: { if (root.menuPick) root.menuPick(mi.modelData.value); root.closeMenu() }
              }
              RowLayout {
                id: miRow
                anchors.fill: parent
                anchors.margins: Tk.padding.medium
                spacing: Tk.spacing.small
                MIcon { Layout.alignment: Qt.AlignVCenter; text: mi.modelData.icon || ""; color: mi.sel ? Colours.m3onTertiaryContainer : Colours.m3onSurfaceVariant }
                MText { Layout.alignment: Qt.AlignVCenter; Layout.fillWidth: true; text: mi.modelData.label; color: mi.sel ? Colours.m3onTertiaryContainer : Colours.m3onSurface }
              }
            }
          }
        }
      }
    }
  }
}
