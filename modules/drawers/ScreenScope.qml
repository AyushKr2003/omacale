import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets as Widgets
import Quickshell.Hyprland
import "../.."
import "../../core/Screens.js" as Screens
import "../../core/IslandMath.js" as IslandMath

// Everything on one monitor, laid out like Caelestia's drawers window: a
// full-screen layer whose background is one SDF blob (frame + drawers, with a
// soft shadow), the bar on one of its edges (the left, in Caelestia), and
// drawers that grow out of the frame.
Scope {
  id: scope

  required property var modelData
  required property var host
  readonly property var screen: modelData
  // Looked up again whenever Hyprland's monitors change. Quickshell deletes a
  // removed monitor's object and makes a new one when it comes back (a
  // DisplayPort screen dropping on wake), and monitorFor() notifies nothing,
  // so bound to it alone this stayed null until the shell restarted.
  readonly property var monitor: { Hyprland.monitors.values; return Hyprland.monitorFor(screen) }
  readonly property var cfg: Config.o

  // The edge the bar is on (Bar.position). Caelestia itself only draws it on
  // the left; the other edges follow Caelestia KDE's drawers: the panel area is
  // inset by the bar on its edge, and a right-hand bar mirrors the drawers that
  // live on the right (session, sidebar, utilities, toasts) over to the left,
  // out of the popouts' way.
  // Per screen (core/Screens.js): this screen's own edge (Settings › Taskbar ›
  // Screens), whether it has a bar at all (Caelestia bar.excludedScreens), and
  // whether the desktop widgets, toasts and OSD show here.
  readonly property var connected: Quickshell.screens.map(s => s.name)
  readonly property string focusedName: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
  readonly property string barPos: Screens.edgeFor(screen.name, Screens.positionsFrom(cfg.bar.screenPositions), host.position)
  readonly property bool barExcluded: !Screens.barOn(screen.name, cfg.bar.excludedScreens, connected)
  readonly property bool desktopHere: Screens.shownOn(screen.name, cfg.background.excludedScreens)
  readonly property bool toastsHere: Screens.targetFor(screen.name, cfg.notifs.screen, focusedName, connected)
  readonly property bool osdHere: Screens.targetFor(screen.name, cfg.osd.screen, focusedName, connected)
  readonly property bool barVert: barPos === "left" || barPos === "right"
  // Settings › Sidebar can pin them to one side whatever the bar's edge.
  readonly property bool mirror: cfg.sidebar.position === "left" || (cfg.sidebar.position !== "right" && barPos === "right")
  // A bottom bar puts utilities on top and the notification sidebar under it
  // (the other way round from every other edge), so the bar's popouts and the
  // utilities' hover corner don't share the bottom-right of the screen.
  readonly property bool flipV: barPos === "bottom"

  // ---------------------------------------------------------- state
  property bool launcher: false
  property bool dashboard: false
  property bool session: false
  property bool powerDial: false
  property bool powerDialActive: false
  onPowerDialChanged: {
    if (powerDial) {
      barFocus = false
      launcher = false; session = false; dashboard = false; dashShortcut = false
      popout = ""; settings = false; sidebar = false; utilities = false; overview = false
      powerDialActive = true
    }
  }
  Connections {
    target: Config.o.session
    function onStyleChanged() {
      if (scope.cfg.session.style !== "dial") scope.powerDial = false
      else scope.session = false
    }
    function onEnabledChanged() {
      if (!scope.cfg.session.enabled) { scope.powerDial = false; scope.session = false }
    }
  }
  property bool settings: false
  onLauncherChanged: morphChanged("launcher", launcher)
  onDashboardChanged: morphChanged("dashboard", dashboard)
  onSessionChanged: morphChanged("session", session)
  // The modal Settings drawer and the sidebar must not cover each other.
  onSettingsChanged: {
    if (settings) sidebar = false
    morphChanged("settings", settings)
  }
  property bool sidebar: false
  // Caelestia's NotifDock clears every popup as it opens, and Notifs shows
  // none while it stays open: the toasts are dismissed, not just hidden.
  onSidebarChanged: {
    if (sidebar) {
      settings = false
      // Release the previous popout (and its keyboard grab) to the sidebar.
      popout = ""
      NotifService.dismissAllPopups()
    }
    morphChanged("sidebar", sidebar)
  }

  // Morph motion's panel switch (core/Morph.qml, components/MorphSwitch.qml):
  // one panel at a time, as Serpantinum's single window, and opening one
  // turns the panel that was up into it. Bar popouts are panels too: one
  // opening from closed takes over from the panel that was up, and a panel
  // opening takes over from an open popout (popout to popout is
  // PopoutContent's own switch). A panel closed shortly before another
  // opens (closeAll before the overview, the launcher handing over to
  // Settings, a hover-opened dashboard let go as the pointer reaches a bar
  // icon) counts as the one that was up, from where it is by then. The
  // sidebar and the utilities it holds are one panel. Off, nothing here runs.
  readonly property var morphPanels: ["dashboard", "launcher", "session", "sidebar", "utilities", "settings", "overview"]
  property var morphLeft: null
  Timer { id: morphLeftTimer; interval: 250; onTriggered: scope.morphLeft = null }
  function morphChanged(name, open) {
    if (!Morph.enabled) return
    if (!open) {
      if (morphSw.isTo(name)) morphSw.stop()
      // Utilities going with the sidebar they were part of leave as it does.
      if (name === "utilities" && morphLeft && morphLeft.name === "sidebar") return
      const r = win.morphRectOf(name)
      if (!r) return
      morphLeft = { name: name, rect: r }
      morphLeftTimer.restart()
      return
    }
    if (name === "utilities" && sidebar) return
    for (const n of morphPanels)
      if (n !== name && scope[n] && !(name === "sidebar" && n === "utilities")) scope[n] = false
    if (name !== "popout" && popout !== "" && !(name === "settings" && win.pHandoff)) popout = ""
    const left = morphLeft
    morphLeft = null
    morphLeftTimer.stop()
    if (left && left.name !== name)
      morphSw.start(win.morphRectOf(left.name) || left.rect, win.morphNames(left.name, false), win.morphNames(name, true))
  }
  Connections {
    target: NotifService
    function onPopupsChanged() { if (scope.sidebar && NotifService.popups.length) Qt.callLater(NotifService.dismissAllPopups) }
  }
  property bool utilities: false
  property bool overview: false
  onOverviewChanged: morphChanged("overview", overview)
  // Caelestia's OSD (modules/osd/Wrapper.qml): out on a volume or brightness
  // change for hideDelay, or while the pointer is on it.
  property bool osd: false
  property bool osdHovered: false
  // hold: 0 is hideDelay, a longer time an Omarchy OSD asked for, -1 out
  // until Omarchy closes it (OsdService.dismissed).
  property int osdHold: 0
  function showOsd(hold) {
    if (hasFullscreen || !cfg.osd.enabled || !osdHere) return
    osdHold = hold || 0
    osd = true
    if (osdHold < 0) osdTimer.stop()
    else osdTimer.restart()
  }
  Timer {
    id: osdTimer
    interval: Math.max(scope.osdHold, scope.cfg.osd.hideDelay)
    onTriggered: if (!scope.osdHovered) scope.osd = false
  }
  Connections {
    target: OsdService
    function onRequested(hold) { scope.showOsd(hold) }
    function onDismissed() { if (!scope.osdHovered) scope.osd = false }
  }
  property bool dashShortcut: false
  // Utilities opened by a shortcut/click stay open; opened by hovering the
  // bottom-right corner they close once the cursor leaves (Caelestia Interactions).
  property bool utilShortcut: false
  property bool barHover: false
  // `omarchy toggle bar` (SUPER+SHIFT+SPACE) takes the bar column away and
  // nothing else: the frame, the reserved edges and every drawer stay, as in
  // Caelestia's non-persistent bar at rest. What points at the bar (its
  // popouts, its focus mode, the hover reveal, the wheel) is off meanwhile.
  // Omarchy's bar toggle, or no bar on this screen: the frame and the drawers stay.
  readonly property bool barOff: host.barHidden || barExcluded
  onBarOffChanged: if (barOff) {
    barFocus = false
    popout = ""
    barHover = false
  }
  property string popout: ""
  property real popoutCenter: 0
  property var trayItem: null
  // Popouts the pointer leaving doesn't close. The tray menu is still swapped
  // by hovering another bar icon; the two that take the keyboard (Caelestia's
  // wirelesspassword and the detached winfo) are "held": only Escape, their own
  // buttons or a click outside (the focus grab clearing) put them away, so
  // crossing the bar doesn't throw away a half-typed password.
  //
  // A popout opened from the keyboard (an Omarchy panel hotkey, IPC) is held
  // too: hovering the bar doesn't swap it, and it has the keys. One opened by
  // the pointer stays exactly Caelestia's.
  property bool popoutKeys: false
  // SUPER+CTRL+0: the bar itself has the keyboard (BarContent's cursor).
  property bool barFocus: false
  onBarFocusChanged: {
    if (barFocus) {
      if (!cfg.bar.persistent) barHover = true
      win.primeFocus()
    } else if (!cfg.bar.persistent && popout === "") barHover = false
  }
  // The bar focus mode switching workspace: Hyprland takes the keyboard (and
  // clears the grab), so take both back rather than treat it as a click away.
  function switchWorkspace(id) {
    Sys.workspace(id)
    wsSettle.restart()
    win.regrab()
  }
  Timer { id: wsSettle; interval: 600 }
  // ---------------------------------------------------- drawer keys
  //
  // No Caelestia original (its drawers are pointer-only). The dashboard
  // opened by its shortcut, the sidebar, and utilities opened by theirs take
  // the keyboard, and one spatial cursor (NavCursor) walks whatever of them
  // is open -- the sidebar and utilities share a panel, so j/k run from one
  // into the other. Settings keeps its own focus and hands its keys over
  // through keyHook. Omarchy's panel keys (KeyNav), plus Tab / 1..4 for
  // dashboard tabs and Shift+X to clear the notifications.
  readonly property bool drawerKeys: !popoutHeld && !barFocus && !launcher && !session && !overview && !settings
    && (sidebar || (dashboard && dashShortcut) || (utilities && utilShortcut))
  onDrawerKeysChanged: if (drawerKeys) win.primeFocus()
  // A note, to-do or new countdown open on the dashboard holds it as its shortcut would: a
  // hover-opened one would close, and never gets the keyboard.
  readonly property bool dashTyping: dashboard && !!dash && dash.typing
  onDashTypingChanged: if (dashTyping) dashShortcut = true
  readonly property bool dashInField: dashTyping && dash.inField
  onDashInFieldChanged: if (!dashInField && drawerKeys) drawerKeyItem.forceActiveFocus()

  NavCursor {
    id: drawerNav
    space: win.contentItem
    active: scope.drawerKeys || scope.settings
    roots: scope.settings ? (scope.nexus && scope.nexus.navRoots ? scope.nexus.navRoots : [])
      : [].concat(scope.dashboard && scope.dash ? scope.dash.navRoots : [],
                  scope.sidebar && scope.sidebarPanel ? scope.sidebarPanel.navRoots : [],
                  (scope.utilities || scope.sidebar) && scope.util ? scope.util.navRoots : [])
  }
  KeyNav {
    id: drawerKeyNav
    onMoveRequested: (dx, dy) => drawerNav.move(dx, dy)
    onActivateRequested: drawerNav.activate()
    onCloseRequested: {
      if (scope.dashTyping) { scope.dash.back(); return }
      scope.dashboard = false; scope.dashShortcut = false
      scope.sidebar = false; scope.utilities = false
    }
    onTabRequested: d => drawerNav.next(d)
    onDeleteRequested: drawerNav.remove()
    onTextKey: t => {
      const h = drawerNav.nearest(drawerNav.cursor, "navText") || drawerNav.roots.find(r => typeof r.navText === "function")
      if (h) h.navText(t)
    }
  }
  // The sidebar's dinosaur game has every key while it is up.
  readonly property var dinoGame: sidebar && !settings && sidebarPanel ? sidebarPanel.game : null
  function drawerKey(e) {
    if (dinoGame) { dinoGame.key(e); return }
    if (e.text === "X") {
      if (sidebar && sidebarPanel) sidebarPanel.navClearAll()
      e.accepted = true
      return
    }
    if (dashboard && dash && !settings) {
      const onTabs = drawerNav.cursor && dash.inTabBar(drawerNav.cursor)
      if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) {
        dash.navTab((e.modifiers & Qt.ShiftModifier) || e.key === Qt.Key_Backtab ? -1 : 1)
        if (onTabs) drawerNav.setCursor(dash.navTabStop())
        e.accepted = true
        return
      }
      if (e.text.length === 1 && e.text >= "1" && e.text <= "9") {
        dash.navTabAt(Number(e.text))
        if (onTabs) drawerNav.setCursor(dash.navTabStop())
        e.accepted = true
        return
      }
    }
    drawerKeyNav.handle(e)
  }

  // After another surface of ours unmaps (the toasts), whatever holds the
  // keyboard takes it again: a primed one re-primes, the rest re-grab.
  function retakeKeys() {
    if (popoutKeys || barFocus || drawerKeys) win.primeFocus()
    else if (win.grabWanted) win.regrab()
  }

  function toggleBarFocus() {
    if (barOff) return
    if (barFocus) { barFocus = false; return }
    closeAll()
    barFocus = true
  }
  readonly property bool popoutHeld: popout === "wirelesspassword" || popout === "winfo" || popoutKeys
  readonly property bool popoutSticky: popout === "traymenu" || popoutHeld
  // The network the password popout is asking for.
  property string appGroup: ""
  property var appMenuItem: null
  property string passwordSsid: ""

  // The drawers, while they exist. As in Caelestia's drawer Wrappers
  // (`Loader { active: shouldBeActive || visible }`), each one is only built
  // while it is open or animating out, and destroyed once it has gone: kept
  // around they cost ~150 MB (their items, and a font engine per text style).
  readonly property var dash: dashLoader.item
  readonly property var launch: launchLoader.item
  readonly property var sess: sessLoader.item
  readonly property var sidebarPanel: sidebarLoader.item
  readonly property var util: utilLoader.item
  readonly property var overviewContent: overviewLoader.item
  readonly property var nexus: nexusLoader.item
  // What a rebuilt drawer should come back to: the dashboard's tab and the
  // settings page (with its back stack) the user left them on.
  // By id, not place: the order can change in Settings while it is closed.
  property string dashTab: "dashboard"
  property string nexusPage: "style"
  property var nexusStack: []
  // ScreenScope under a name no drawer shadows: Sidebar and Utilities have a
  // `scope` property of their own, which a binding inside their (inline,
  // on-demand) component would resolve `scope` to.
  readonly property var screenScope: scope

  property string popoutWas: ""
  onPopoutChanged: {
    if (popout === "") {
      if (popoutKeys && !cfg.bar.persistent && !barFocus) barHover = false
      popoutKeys = false
      // A popout opened from the bar focus mode gives the keys back to it.
      if (barFocus) Qt.callLater(() => bar.takeKeys())
      morphChanged("popout", false)
    } else if (popoutWas === "") morphChanged("popout", true)
    popoutWas = popout
  }

  // Open a bar popout with the keyboard (Bar.summonBarWidget, IPC popout).
  // Opens, never toggles: the host asks isBarWidgetOpen first.
  function openPopoutKeys(name) {
    if (barOff) return
    if (session) session = false
    if (powerDial) powerDial = false
    popoutCenter = bar.popoutCenterFor(name)
    popoutKeys = true
    popout = name
    if (!cfg.bar.persistent) barHover = true
    win.primeFocus()
  }
  function taskbarAppsState() {
    const entry = bar.entryFor("apps")
    return { screen: screen.name, edge: barPos,
      ready: !!entry && (entry.empty || (entry.shown && entry.width > 0 && entry.height > 0)) }
  }
  // The status group's popouts that have an icon on the bar, in bar order.
  function statusPopouts() { return bar.statusPopouts() }
  // Tab in a keyboard popout: the next status popout down the bar, wrapping
  // (from one that isn't a status popout, the first or last).
  function tabPopout(d) {
    const list = statusPopouts()
    if (!list.length) return
    const i = list.indexOf(popout)
    const next = i < 0 ? (d > 0 ? 0 : list.length - 1) : (i + d + list.length) % list.length
    if (list[next] !== popout) openPopoutKeys(list[next])
  }

  Component.onCompleted: host.registerScope(scope)
  Component.onDestruction: host.unregisterScope(scope)

  function closeAll() {
    barFocus = false
    launcher = false; session = false; powerDial = false; dashboard = false; dashShortcut = false; popout = ""; settings = false; sidebar = false; utilities = false; overview = false
  }

  onUtilitiesChanged: {
    utilShortcut = utilities && !interactions.inBottomUtil(interactions.mouseX, interactions.mouseY)
    morphChanged("utilities", utilities)
  }

  Connections {
    target: scope.host
    function onToggleRequested(name, screenName, arg) {
      if (screenName !== scope.screen.name) return
      if (name === "close") { scope.closeAll(); return }
      if (name !== "session") scope.powerDial = false
      // Caelestia only reaches the window info panel from the active-window
      // popout; the IPC opens it straight away, centred on the bar.
      if (name === "windowInfo") {
        if (scope.popout === "winfo") scope.popout = ""
        else { scope.popoutCenter = scope.barVert ? scope.screen.height / 2 : scope.screen.width / 2; scope.popout = "winfo" }
        return
      }
      if (name === "launcher" && scope.cfg.launcher.enabled) {
        // With a mode ("wallpaper" / "theme" / "menu" / "clipboard" / "emoji") it opens
        // onto it, and only closes if that mode is already showing.
        const mode = arg === "wallpaper" ? "wallpapers" : arg === "theme" ? "themes" : arg === "menu" ? "menu" : arg === "clipboard" || arg === "emoji" ? arg : ""
        if (mode && !(scope.launcher && launch && launch.mode === mode)) { scope.launcher = true; launch.openMode(arg) }
        else scope.launcher = !scope.launcher
      }
      else if (name === "session" && scope.cfg.session.enabled) {
        if (scope.cfg.session.style === "dial") scope.powerDial = !scope.powerDial
        else scope.session = !scope.session
      }
      else if (name === "settings" && (scope.settingsWindow || Config.o.general.settingsWindow)) {
        scope.popout = ""
        // Onto a page: a new window, since the old one may be on another workspace.
        if (arg) { scope.settingsWindow = false; scope.settingsWindow = true; settingsWin.item.view.go(arg) }
        else scope.settingsWindow = !scope.settingsWindow
      }
      else if (name === "settings") {
        // With a page id it opens (never toggles) straight onto that page.
        if (arg) {
          // From a popout's settings button: that popout's blob becomes
          // Settings, travelling to the middle as it grows (Caelestia
          // bar/popouts/Wrapper.qml detach("any")).
          if (!scope.settings) win.handOffPopout()
          scope.popout = ""; scope.settings = true; nexus.go(arg)
        }
        else {
          // Settings suspends hover handling, so dismiss the popout before it can get stuck.
          if (!scope.settings) scope.popout = ""
          scope.settings = !scope.settings
        }
      }
      // The session menu stays: it moves over to sit against the sidebar.
      else if (name === "sidebar" && (!scope.cfg.sidebar || scope.cfg.sidebar.enabled)) scope.sidebar = !scope.sidebar
      else if (name === "utilities" && (!scope.cfg.utilities || scope.cfg.utilities.enabled)) {
        if (scope.session) scope.session = false
        scope.utilities = !scope.utilities
      }
      else if (name === "overview" && scope.cfg.overview.enabled) {
        if (!scope.overview) scope.closeAll()
        scope.overview = !scope.overview
      }
      else if (name === "dashboard" && scope.cfg.dashboard.enabled) {
        if (arg && scope.dashboard && dash) { dash.selectTab(arg); return }
        scope.dashboard = !scope.dashboard
        scope.dashShortcut = scope.dashboard
        if (arg && dash) dash.selectTab(arg)
      }
    }
  }

  // ------------------------------------------------------ fullscreen
  // Real fullscreen only (`fullscreen` 2), Caelestia's test in
  // ContentWindow.qml. Not the workspace's `hasfullscreen`, which is also true
  // for a maximized window (SUPER+ALT+F, "Full width"): that one leaves our
  // top-layer surface and the reserved edges alone, so the frame stays.
  readonly property bool hasFullscreen: {
    const ws = monitor ? monitor.activeWorkspace : null
    return !!(ws && ws.toplevels.values.some(t => t.lastIpcObject && t.lastIpcObject.fullscreen > 1))
  }
  Connections {
    target: Hyprland
    function onRawEvent(e) {
      if (["fullscreen", "workspace", "openwindow", "closewindow", "movewindow", "changefloatingmode"].indexOf(e.name) >= 0) {
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
      }
    }
  }
  onHasFullscreenChanged: {
    osd = false
    osdHovered = false
    launcher = false
    session = false
    dashboard = false
    dashShortcut = false
    popout = ""
    sidebar = false
    utilities = false
  }

  // --------------------------------------------- reserved screen edges
  component Reserve: PanelWindow {
    screen: scope.screen
    WlrLayershell.namespace: "omacale-reserve"
    mask: Region {}
    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
  }
  // What an edge reserves: the frame's border, or the bar's breadth on its own.
  function zoneFor(edge) {
    return IslandMath.zoneFor(edge, barPos, cfg.bar.persistent, barOff, Tk.islands, Tk.barZone, Tk.barWidth, Tk.border)
  }
  Reserve { anchors.left: true; exclusiveZone: scope.zoneFor("left") }
  Reserve { anchors.top: true; exclusiveZone: scope.zoneFor("top") }
  Reserve { anchors.right: true; exclusiveZone: scope.zoneFor("right") }
  Reserve { anchors.bottom: true; exclusiveZone: scope.zoneFor("bottom") }

  // Desktop clock and visualiser, under the windows (Caelestia's background).
  // The desktop clock and visualiser, on the screens they aren't excluded from.
  LazyLoader {
    active: scope.desktopHere
    Background {
      screen: scope.screen
      barPos: scope.barPos
      barZone: scope.zoneFor(scope.barPos)
      onDrawerRequested: (name, arg) => scope.host.toggleRequested(name, scope.screen.name, arg)
    }
  }

  // The lock card drawn above the session lock, and its closing after
  // Omarchy has dropped the lock (LockFx, LockUnlockFx). Up from the lock
  // until the closing has played.
  LazyLoader {
    active: !!LockFx.screens[scope.screen.name]
    LockUnlockFx {
      shellScreen: scope.screen
    }
  }

  // Full-screen radial power dial overlay (session.style === "dial").
  LazyLoader {
    active: scope.powerDial || scope.powerDialActive
    PowerWindow {
      screenScope: scope
      barContent: win.barContent
      opened: scope.powerDial
      onFinished: if (!scope.powerDial) scope.powerDialActive = false
    }
  }

  // One stack per output. The frame owns the normal desktop popup. Keep
  // the overlay for fullscreen (above the frame), islands and hidden bars.
  readonly property bool floatingNotifs: hasFullscreen || Tk.islands || barOff || !cfg.notifs.popups.framed
  readonly property bool showNotifs: NotifService.popupsEnabled && toastsHere
  readonly property real notifPad: Math.max(0, Tk.padding.large - Tk.frameBorder)
  readonly property real toastInset: Tk.islands ? Tk.islandGap : Tk.border + notifPad
  // Toasts sit in the top-right corner, the top-left one when the bar is on the
  // right (Caelestia KDE's auto position), and below a bar on the top edge.
  readonly property real toastTop: Tk.islands ? (barPos === "top" ? Math.max(Tk.islandGap, win.bw) : Tk.islandGap) : toastInset + (barPos === "top" ? Math.max(0, win.bw - Tk.border) : 0)

  PanelWindow {
    id: toastWin

    screen: scope.screen
    // Kept up through the outro so the last toast can finish leaving. The
    // first half of the test is deliberately computed outside this window, so
    // a surface that was taken down can always bring itself back.
    visible: scope.floatingNotifs && scope.showNotifs
      && ((NotifService.visiblePopups.length > 0 && !scope.sidebar) || toastStack.implicitHeight > 0)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "omacale-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    // One fixed, full-screen surface, as Omarchy's own popup window uses: a
    // surface that resizes as toasts come and go lets the compositor scale a
    // stale buffer for a frame, which squashes the cards.
    anchors { top: true; bottom: true; left: true; right: true }

    // Only the cards themselves take input; everything else on this surface
    // is click-through, so the overlay never eats a press.
    mask: Region { item: toastStack }

    // Taking this surface down makes Hyprland hand the keyboard to a window,
    // even from a panel that holds it: opening the sidebar over a toast (the
    // toasts get out of its way) or the last toast timing out under an open
    // drawer left h/j/k/l going to the window behind. Take the keys back.
    onVisibleChanged: if (!visible) scope.retakeKeys()

    NotifPopups {
      id: toastStack

      // In the corner by x/y: an anchor that a binding clears doesn't reliably
      // let go, and the bar can move to the other side while the shell runs.
      x: scope.mirror ? scope.toastInset : parent.width - width - scope.toastInset
      y: scope.toastTop

      width: implicitWidth
      height: implicitHeight
      // Caelestia notifications/Content.qml: the stack stops short of the
      // session menu and of utilities (when they share its corner's side).
      maxHeight: {
        let h = scope.screen.height - scope.toastTop - scope.toastInset
        if (scope.session) h = Math.min(h, win.sy - (Tk.islands ? Tk.islandGap : Math.max(0, Tk.padding.large - Tk.frameBorder)) - scope.toastTop)
        if (scope.utilities && !scope.flipV)
          h = Math.min(h, Tk.islands ? scope.screen.height - win.uh - scope.toastTop - Tk.islandGap * 2 : scope.screen.height - win.uh - Tk.border * 2 - Tk.padding.large * 2 - Tk.spacing.extraLarge)
        return Math.max(0, h)
      }
      // The notification centre shows the same notifications in full, so the
      // toasts get out of its way (Caelestia's Notifs.shouldShowPopup).
      suppressed: !scope.showNotifs || scope.sidebar || !scope.floatingNotifs
      mirrored: scope.mirror
    }
  }

  // Caelestia's facePicker (dashboard/Wrapper.qml), for Face to copy. Omacale's
  // own FileDialog, not the native one: that one is GTK3's, built inside the
  // shell process, and a fatal in it took the whole shell down (issue #5).
  FileDialog {
    id: facePicker
    title: "Select a profile picture"
    filterLabel: "Image files"
    filters: imageSuffixes
    onAccepted: path => Face.set(path)
  }

  // A file for a Settings page (Settings.fileRequested). The drawer gives way
  // while the dialog is up, as the dashboard does for the face picker, and
  // comes back on the same page; the Settings window just stays.
  property var filePick: null
  property bool fileReopen: false
  function requestFile(title, filters, pick, fromDrawer, selectFolder = false) {
    filePick = pick
    fileReopen = fromDrawer
    filePicker.title = title
    filePicker.filters = filters
    filePicker.selectFolder = selectFolder
    if (fromDrawer) settings = false
    filePicker.open()
  }
  // Settings › Wallpaper & style's buttons: the drawer makes way for the picker.
  function openPicker(kind, fromDrawer) {
    if (fromDrawer) settings = false
    if (kind === "theme") host.openThemes()
    else host.openWallpapers()
  }
  FileDialog {
    id: filePicker
    filterLabel: "Image files"
    onAccepted: path => { if (scope.filePick) scope.filePick(path); scope.filePick = null; if (scope.fileReopen) fileReopenTimer.start() }
    onRejected: { scope.filePick = null; if (scope.fileReopen) fileReopenTimer.start() }
  }
  // A beat after the dialog's window goes: Hyprland hands the keyboard back as
  // it closes, which would clear the drawer's focus grab and close it again.
  Timer { id: fileReopenTimer; interval: 300; onTriggered: scope.settings = true }

  // Settings popped out into a real window.
  property bool settingsWindow: false
  // On a page, in the drawer or the window (Bar's panel hotkeys).
  function settingsOn(page) { return (settings || settingsWindow) && nexusPage === page }
  function closeSettings() { settings = false; settingsWindow = false }
  LazyLoader {
    id: settingsWin
    active: scope.settingsWindow
    FloatingWindow {
      readonly property alias view: winSettings
      visible: true
      // Floated and outlined by Bar.applyWindowRule, by this title.
      title: "Omacale Settings"
      surfaceFormat.opaque: false
      color: Colours.m3surface
      implicitWidth: winSettings.implicitWidth
      implicitHeight: winSettings.implicitHeight
      minimumSize.width: Tk.sizes.nexusMinWidth
      minimumSize.height: Tk.sizes.nexusMinHeight
      onVisibleChanged: if (!visible) scope.settingsWindow = false
      Settings {
        id: winSettings
        anchors.fill: parent
        isWindow: true
        screenWidth: scope.screen.width
        screenHeight: scope.screen.height
        version: scope.host.version
        pageId: scope.nexusPage
        stack: scope.nexusStack
        onPageIdChanged: scope.nexusPage = pageId
        onStackChanged: scope.nexusStack = stack
        onCloseRequested: scope.settingsWindow = false
        onFileRequested: (title, filters, pick) => scope.requestFile(title, filters, pick, false)
        onFolderRequested: (title, pick) => scope.requestFile(title, [], pick, false, true)
        onPickerRequested: kind => scope.openPicker(kind, false)
      }
    }
  }

  PanelWindow {
    id: win

    readonly property alias barContent: bar
    screen: scope.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "omacale"
    WlrLayershell.layer: win.modal ? WlrLayer.Overlay : WlrLayer.Top
    // A keyboard-opened popout primes Exclusive first, as Omarchy's
    // KeyboardPanel does: this window is always mapped, and Hyprland doesn't
    // offer an already-mapped surface the keyboard when it merely changes
    // from None to OnDemand. OnDemand afterwards gives pointer hit-testing
    // back to other surfaces (and outputs).
    WlrLayershell.keyboardFocus: (scope.popoutKeys || scope.barFocus || scope.drawerKeys) && !win.focusPrimed ? WlrKeyboardFocus.Exclusive
      : scope.launcher || scope.session || scope.settings || scope.overview || scope.popoutHeld || scope.barFocus || scope.drawerKeys ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }

    // Fullscreen collapses the frame into the screen edges.
    property real fs: scope.hasFullscreen ? 1 : 0
    Behavior on fs { Anim {} }

    // Wallpaper luminance for Colours.layer; one sampler serves every screen.
    Loader {
      active: scope.screen === Quickshell.screens[0]
      sourceComponent: WallLuminance {}
    }
    // Auto-hiding bar (Caelestia's non-persistent bar).
    readonly property bool barShown: !scope.barOff && (scope.cfg.bar.persistent || scope.barHover)
    property real barProg: barShown ? 1 : 0
    // Caelestia BarWrapper: out on the default spatial curve, back in on
    // emphasized.
    Behavior on barProg { Anim { type: win.barShown ? "spatial" : "emphasized" } }

    // Suppress inline-row transitions during initial startup layout.
    property bool ready: false
    Component.onCompleted: Qt.callLater(() => win.ready = true)

    // How far the bar reaches in from its edge (barReach), and the panel
    // area's inset on the bar's edge (bw) and the other edges (bt). Off,
    // barReach equals bw.
    readonly property real barReach: IslandMath.barReach(Tk.islands, Tk.border, Tk.barWidth, Tk.barZone, barProg, fs)
    readonly property real bw: IslandMath.barInset(Tk.islands, Tk.border, Tk.barWidth, Tk.barZone, Tk.islandGap, barProg, fs)
    readonly property real bt: IslandMath.edgeInset(Tk.islands, Tk.border, Tk.islandGap, fs)
    // Panel area (Caelestia's Panels item)
    readonly property real ax: scope.barPos === "left" ? bw : bt
    readonly property real ay: scope.barPos === "top" ? bw : bt
    readonly property real rightInset: scope.barPos === "right" ? bw : bt
    readonly property real bottomInset: scope.barPos === "bottom" ? bw : bt
    readonly property real sideInset: scope.mirror ? ax : rightInset
    readonly property real aw: width - ax - rightInset
    readonly property real ah: height - ay - bottomInset
    function hideExtra(inset) { return IslandMath.hideExtra(Tk.islands, inset) }
    // Bar island rects shifted to window coordinates as the bar slides.
    readonly property var barIslandRects: Tk.islands && bar.visible ? IslandMath.shiftedRects(bar.islandRects || [], bar.x, bar.y) : []
    function fitsInTopBarCenter(itemWidth) {
      return IslandMath.fitsInline({
        islands: Tk.islands,
        barPos: scope.barPos,
        islandMode: Tk.islandMode,
        barVisible: bar.visible,
        centerFree: !!bar.centerFree,
        startReach: bar.startReach !== undefined ? bar.startReach : Tk.islandGap,
        endReach: bar.endReach !== undefined ? bar.endReach : win.width - Tk.islandGap,
        screenWidth: win.width,
        gap: Tk.islandGap,
        itemWidth: itemWidth
      })
    }

    // Drawers on the right of the screen (the left, with a right-hand bar):
    // where one of width w sits, off = 0 open to 1 away, and the part of the
    // area it shows, which is what the input mask keeps. `off` is not
    // clamped: the spatial curve overshoots, and the drawer comes a few px
    // off its wall and back, as Caelestia's do (the blob's corner fill keeps
    // it joined to the frame meanwhile).
    function sideX(w, off) {
      const hide = w + 5 + hideExtra(sideInset)
      return scope.mirror ? ax - hide * off : ax + aw - w + hide * off
    }
    function sideMaskX(x) { return scope.mirror ? ax : x }
    function sideMaskW(x, w) { return scope.mirror ? Math.max(0, x + w - ax) : Math.max(0, ax + aw - x) }

    // -------------------------------------------------- drawer motion
    // Each drawer's 0 open / 1 away: on Caelestia's curves (the *OffC), or,
    // with liquid motion on for it (Settings › Motion), on its
    // LiquidDrawer's spring (see "liquid" below). With Serpantinum motion
    // the *OffC run on its curves instead (Morph.type), and the content
    // comes in on its MorphDrawer (see "serpantinum" below).
    readonly property bool dOpen: scope.dashboard
    readonly property bool lOpen: scope.launcher
    readonly property bool sOpen: scope.session
    // A detached popout flies back to the bar before it slides away.
    readonly property bool pOpen: scope.popout !== "" || pDet > 0.001
    readonly property bool nOpen: scope.settings
    readonly property bool oOpen: scope.overview
    readonly property bool sbOpen: scope.sidebar
    // The clipboard preview, out while the launcher shows clipboard rows.
    readonly property bool cpOpen: scope.launcher && !!launch && launch.previewWanted
    // Utilities give way to the session menu, unless the sidebar holds them
    // (Caelestia utilities/Wrapper.qml shouldBeActive).
    readonly property bool uOpen: scope.sidebar || (scope.utilities && !scope.session)
    // The OSD gives way to utilities (Caelestia osd/Wrapper.qml shouldBeActive).
    readonly property bool osdOpen: scope.osd && scope.cfg.osd.enabled && !scope.utilities
    property real dOffC: dOpen ? 0 : 1
    property real lOffC: lOpen ? 0 : 1
    property real sOffC: sOpen ? 0 : 1
    property real pOffC: pOpen ? 0 : 1
    property real nOffC: nOpen ? 0 : 1
    property real oOffC: oOpen ? 0 : 1
    property real sbOffC: sbOpen ? 0 : 1
    property real cpOffC: cpOpen ? 0 : 1
    property real uOffC: uOpen ? 0 : 1
    property real osdOffC: osdOpen ? 0 : 1
    property real notchOff: notch.shown ? 0 : 1
    Behavior on notchOff { Anim {} }
    Behavior on dOffC { id: dOffB; enabled: !dLiq.active; Anim { type: Morph.type(dOffB, "spatial") } }
    Behavior on lOffC { id: lOffB; enabled: !lLiq.active; Anim { type: Morph.type(lOffB, "spatial") } }
    Behavior on sOffC { id: sOffB; enabled: !sLiq.active; Anim { type: Morph.type(sOffB, "spatial") } }
    Behavior on pOffC { id: pOffB; enabled: !pLiq.active; Anim { type: Morph.type(pOffB, "spatial") } }
    // Caelestia bar/popouts/Wrapper.qml: detach() moves on the slow spatial
    // curve, close() on the default one.
    Behavior on nOffC { id: nOffB; enabled: !nLiq.active; Anim { type: Morph.type(nOffB, scope.settings ? "slowSpatial" : "spatial") } }
    // As Settings: out on the slow spatial curve, back on the default one.
    // Floating, Settings' curves (slow spatial out, default back); attached
    // to the top or bottom edge, the dashboard's and launcher's (default
    // spatial both ways).
    Behavior on oOffC { id: oOffB; enabled: !oLiq.active; Anim { type: Morph.type(oOffB, scope.overview && !win.oAttached ? "slowSpatial" : "spatial") } }
    Behavior on sbOffC { id: sbOffB; enabled: !sbLiq.active; Anim { type: Morph.type(sbOffB, "spatial") } }
    Behavior on cpOffC { id: cpOffB; enabled: !cpLiq.active; Anim { type: Morph.type(cpOffB, "spatial") } }
    Behavior on uOffC { id: uOffB; enabled: !uLiq.active; Anim { type: Morph.type(uOffB, "spatial") } }
    Behavior on osdOffC { id: osdOffB; enabled: !osdLiq.active; Anim { type: Morph.type(osdOffB, "spatial") } }
    readonly property real dOff: morphSw.off("dashboard", dLiq.active ? dLiq.off : dOffC)
    readonly property real lOff: morphSw.off("launcher", lLiq.active ? lLiq.off : lOffC)
    readonly property real sOff: morphSw.off("session", sLiq.active ? sLiq.off : sOffC)
    readonly property real pOff: morphSw.off("popout", pLiq.active ? pLiq.off : pOffC)
    readonly property real nOff: morphSw.off("settings", nLiq.active ? nLiq.off : nOffC)
    readonly property real oOff: morphSw.off("overview", oLiq.active ? oLiq.off : oOffC)
    readonly property real sbOff: morphSw.off("sidebar", sbLiq.active ? sbLiq.off : sbOffC)
    readonly property real cpOff: morphSw.off("clipboard", cpLiq.active ? cpLiq.off : cpOffC)
    readonly property real uOff: morphSw.off("utilities", uLiq.active ? uLiq.off : uOffC)
    readonly property real osdOff: osdLiq.active ? osdLiq.off : osdOffC
    // How far each slides. Liquid, never past open: a spring overshoots far
    // more than Caelestia's curves, and LiquidDrawer.rect turns the
    // overshoot into length instead, so the drawer stays on its wall. The
    // drop style grows a drawer in its open place (LiquidDrawer.rect).
    function slid(liq, off) { return liq.drop ? 0 : liq.active ? Math.max(0, off) : off }
    readonly property real dS: slid(dLiq, dOff)
    readonly property real lS: slid(lLiq, lOff)
    readonly property real sS: slid(sLiq, sOff)
    readonly property real pS: slid(pLiq, pOff)
    readonly property real cpS: slid(cpLiq, cpOff)
    readonly property real osdS: slid(osdLiq, osdOff)
    readonly property real oS: slid(oLiq, oOff)
    readonly property real sbS: slid(sbLiq, sbOff)
    readonly property real uS: slid(uLiq, uOff)

    // Visibility flags
    readonly property bool dVis: dOff < 1
    readonly property bool lVis: lOff < 1
    readonly property bool sVis: sOff < 1
    readonly property bool pVis: pOff < 1
    readonly property bool nVis: nOff < 0.999
    readonly property bool oVis: oOff < 0.999
    // Settings and the overview are modal: the whole screen takes input so a
    // press outside them closes, and the other drawers stop carving the mask.
    readonly property bool modal: nVis || oVis
    readonly property bool uVis: uOff < 1
    readonly property bool sbVis: sbOff < 1
    readonly property bool osdVis: osdOff < 1
    readonly property bool notchVis: notchOff < 1

    // Dashboard (top centre)
    readonly property real dw: (dash && dash.implicitWidth) || Tk.px(854)
    readonly property real dh: dash ? dash.implicitHeight : 0
    readonly property real dx: ax + Math.round((aw - dw) / 2)
    readonly property bool dashInline: fitsInTopBarCenter(dw)
    property real dashInlineShift: dashInline ? 1 : 0
    Behavior on dashInlineShift { enabled: win.ready; Anim {} }
    readonly property real dBaseY: ay + (Tk.islandGap - ay) * dashInlineShift
    readonly property real dy: dBaseY + (-dh - 5 - hideExtra(dBaseY)) * dS
    // Launcher (bottom centre)
    readonly property real lw: launch ? launch.implicitWidth : 0
    property real lh: launch ? launch.implicitHeight : 0
    readonly property real lx: ax + Math.round((aw - lw) / 2)
    readonly property real ly: ay + ah - lh + (lh + 5 + hideExtra(bottomInset)) * lS
    // Clipboard preview (bottom, right of the launcher), Caelestia PR #1298's
    // ClipboardPreview: its own panel a gap from the launcher, sized to what
    // it shows (ClipboardPreview.fit): an image to its aspect ratio, up to the
    // room right of the launcher; text 400px wide and as tall as the text.
    // Neither is ever taller than the launcher itself. The last row stays on it while it slides away.
    readonly property bool cpVis: cpOff < 1
    property var cpRow: null
    readonly property real cpPadH: Tk.padding.large * 2
    readonly property real cpPadV: Tk.padding.large + Math.max(0, Tk.padding.large - Tk.frameBorder)
    // The PR's gap is spacing.large + 4. Here it is two frame fillets wide,
    // so each panel's arc into the frame is full-size and the two meet flat
    // on it as one round U (blob.frag narrows them if it is ever less).
    readonly property real cpGap: Tk.islands ? Tk.islandGap : Tk.smoothing * 2
    readonly property real cpMaxW: Math.max(Tk.px(200), Math.min(Tk.px(640), ax + aw - (lx + lw + cpGap) - Tk.padding.large) - cpPadH)
    readonly property real cpMaxH: Math.max(Tk.px(80), lh - cpPadV)
    readonly property size cpFit: cpLoader.item ? cpLoader.item.fit : Qt.size(0, 0)
    readonly property real cpTextW: Tk.px(400) - cpPadH
    property real cpw: cpFit.width > 0 ? cpFit.width + cpPadH : Tk.px(400)
    property real cph: cpFit.height > 0 ? cpFit.height + cpPadV : lh
    Behavior on cpw { enabled: win.cpOff < 1; Anim {} }
    Behavior on cph { enabled: win.cpOff < 1; Anim {} }
    readonly property real cpx: lx + lw + cpGap
    readonly property real cpy: ay + ah - cph + (cph + 5 + hideExtra(bottomInset)) * cpS
    // Session (right centre). With the sidebar out it sits against the
    // sidebar instead of the frame, and slides out from behind it, clipped at
    // its edge (Caelestia Panels.qml sessionWrapper, session/Wrapper.qml
    // sidebarOffset).
    readonly property real sw: sess ? sess.implicitWidth : 0
    readonly property real sh: sess ? sess.implicitHeight : 0
    readonly property real sShift: IslandMath.sessionShift(sbVis, sbw, sbOff, Tk.islandGap)
    readonly property real sHide: sw + 5 + hideExtra(sideInset) + (sbVis ? 14 : 0)
    readonly property real sx: scope.mirror ? ax + sShift - sHide * sS : ax + aw - sShift - sw + sHide * sS
    readonly property real sy: ay + Math.round((ah - sh) / 2)
    // The session's clip: the panel area short of the sidebar.
    readonly property real sClipX: scope.mirror ? ax + sShift : ax
    readonly property real sClipW: Math.max(0, aw - sShift)
    readonly property real sMaskX: Math.max(sx, sClipX)
    readonly property real sMaskW: Math.max(0, Math.min(sx + sw, sClipX + sClipW) - sMaskX)
    // OSD (right centre, the left with a right-hand bar). It comes out of
    // whatever is open on that edge -- the session menu, the sidebar, or the
    // frame -- sliding from behind it (Caelestia Panels.qml osdWrapper, whose
    // right margin is the session's visible width past the sidebar's).
    readonly property real osdW: osdLoader.item ? osdLoader.item.implicitWidth : osdLastW
    readonly property real osdH: osdLoader.item ? osdLoader.item.implicitHeight : osdLastH
    // The OSD is built only while it is out, but the hover zone beside it
    // (inOsd) is as tall as the OSD, as Caelestia's, whose OSD is always
    // built. While it isn't, keep the size it last had -- before it has ever
    // been out, one slider's -- or the zone shrinks to the edge's middle row
    // plus the frame's rounding, a single pixel with a square frame.
    property real osdLastW: Tk.sizes.osdSliderWidth + Tk.padding.large * 2
    property real osdLastH: Tk.sizes.osdSliderHeight + Tk.padding.large * 2
    Binding { target: win; property: "osdLastW"; value: osdLoader.item ? osdLoader.item.implicitWidth : 0; when: !!osdLoader.item; restoreMode: Binding.RestoreNone }
    Binding { target: win; property: "osdLastH"; value: osdLoader.item ? osdLoader.item.implicitHeight : 0; when: !!osdLoader.item; restoreMode: Binding.RestoreNone }
    readonly property real osdShift: IslandMath.osdShift(sbVis, sbw, sbOff, sVis, sw, sOff, Tk.islandGap)
    readonly property real osdHide: osdW + 5 + hideExtra(sideInset) + (sbVis || sVis ? 12 : 0)
    readonly property real osdX: scope.mirror ? ax + osdShift - osdHide * osdS : ax + aw - osdShift - osdW + osdHide * osdS
    readonly property real osdY: ay + Math.round((ah - osdH) / 2)
    // The edge it comes out of, and the part of it the panel area shows.
    readonly property real osdEdge: scope.mirror ? ax + osdShift : ax + aw - osdShift
    readonly property real osdMaskX: scope.mirror ? Math.max(osdEdge, osdX) : osdX
    readonly property real osdMaskW: scope.mirror ? Math.max(0, osdX + osdW - osdMaskX) : Math.max(0, Math.min(osdX + osdW, osdEdge) - osdX)
    // Notch (top centre), the fork's modules/notch. Even sizes, so what is
    // centred in it stays on whole pixels.
    readonly property real notchW: 2 * Math.round(notch.implicitWidth / 2)
    readonly property real notchH: 2 * Math.round(notch.implicitHeight / 2)
    readonly property real notchX: ax + Math.round((aw - notchW) / 2)
    readonly property bool notchInline: fitsInTopBarCenter(notch.implicitWidth)
    property real notchInlineShift: notchInline ? 1 : 0
    Behavior on notchInlineShift { enabled: win.ready; Anim {} }
    readonly property real notchBaseY: ay + (Tk.islandGap - ay) * notchInlineShift
    readonly property real notchY: notchBaseY + (-notchH - 5 - hideExtra(notchBaseY)) * notchOff
    // A popout of a bar on the top edge comes out right where the notch is,
    // unless the notch sits inline in the bar above it.
    readonly property bool notchUnderPopout: scope.barPos === "top" && !notchInline && pOpen
      && pa < notchX + notchW + Tk.smoothing && pa + pwTarget > notchX - Tk.smoothing
    // Popout (against the bar's edge, beside its icon)
    // Caelestia's ClipWrapper places the popout from the page's final size
    // (nonAnimHeight), so it moves straight to its spot while the size
    // animates; placing it from the animated `ph` made it drift.
    readonly property real pwTarget: pop.implicitWidth + Tk.padding.large * 2
    readonly property real phTarget: pop.implicitHeight + Tk.padding.large * 2
    property real pw: pwTarget
    property real ph: phTarget
    // Opening from closed: a page's Layout only reports its size on the next
    // polish, after pOff has started moving. Snap until it has settled, so the
    // popout opens in place instead of sliding from the last page's geometry.
    property bool pSettled: true
    Timer { id: pSettle; interval: 60; onTriggered: win.pSettled = true }
    Connections {
      target: scope
      function onPopoutChanged() {
        if (scope.popout !== "") win.pHandoff = false
        if (scope.popout !== "" && win.pOff >= 0.999) { win.pSettled = false; pSettle.restart() }
      }
    }
    readonly property bool pAnimate: pOff < 1 && pSettled
    property real pFade: scope.popout !== "" ? 1 : 0
    Behavior on pFade { Anim { type: "effects" } }
    // Morph motion: a switch reshapes the popout on Serpantinum's curve
    // (Main.qml morphDurationSwitch, 300ms OutCubic) instead.
    Behavior on pw { enabled: win.pAnimate; Anim { type: Morph.enabled ? "morphIn" : "spatial" } }
    Behavior on ph { enabled: win.pAnimate; Anim { type: Morph.enabled ? "morphIn" : "spatial" } }
    // Along the bar: centred on its icon, kept inside the panel area.
    property real pa: {
      const size = scope.barVert ? phTarget : pwTarget
      const lo = scope.barVert ? ay : ax
      const span = scope.barVert ? ah : aw
      return Math.max(lo, Math.min(scope.popoutCenter - size / 2, lo + span - size))
    }
    Behavior on pa { enabled: win.pAnimate; Anim { type: Morph.enabled ? "morphIn" : "spatial" } }
    // Across the bar: out of its edge, sliding in from behind it. A popout
    // pressed against an end of the panel area squares its corner there by
    // itself (the blob's corner fill), as Caelestia's does.
    readonly property real pax: scope.barVert ? (scope.barPos === "left" ? ax + (-pw - 5 - hideExtra(ax)) * pS : ax + aw - pw + (pw + 5 + hideExtra(rightInset)) * pS) : pa
    readonly property real pay: scope.barVert ? pa : (scope.barPos === "top" ? ay + (-ph - 5 - hideExtra(ay)) * pS : ay + ah - ph + (ph + 5 + hideExtra(bottomInset)) * pS)
    // Detached (the window info panel): the popout leaves the bar and floats
    // in the middle of the panel area over a scrim, and on closing flies back
    // to the bar before it slides in (Caelestia bar/popouts/Wrapper.qml
    // detach(), ClipWrapper.qml).
    readonly property bool pDetachWanted: scope.popout === "winfo"
    property real pDetC: pDetachWanted ? 1 : 0
    Behavior on pDetC { enabled: !pLiq.active; Anim {} }
    // Liquid, the flight is a spring too; it stops at the bar on the way back.
    Spring {
      id: pDetSpring
      live: pLiq.active
      target: win.pDetachWanted ? 1 : 0
      absorb: 0
      stiffness: Liquid.stiffness
      damping: Liquid.damping
    }
    readonly property real pDet: pLiq.active ? pDetSpring.value : pDetC
    readonly property real px: pax + (ax + Math.round((aw - pw) / 2) - pax) * pDet
    readonly property real py: pay + (ay + Math.round((ah - ph) / 2) - pay) * pDet
    // What of it the panel area shows.
    readonly property real pcx: Math.max(ax, px)
    readonly property real pcy: Math.max(ay, py)
    readonly property real pcw: Math.max(0, Math.min(ax + aw, px + pw) - pcx)
    readonly property real pch: Math.max(0, Math.min(ay + ah, py + ph) - pcy)
    // The shader rect reaches 20% behind the bar so the popout never comes
    // off it, even squashed by its deformation (Caelestia's extraWidth, gone
    // once detached).
    readonly property real pExtra: Tk.islands ? 0 : 0.2 * (1 - pDet)
    readonly property real pGapBridge: Tk.islands && pVis && !pDetachWanted && pDet < 0.01 ? Tk.islandGap : 0
    readonly property real prx: px - (scope.barPos === "left" ? pw * pExtra : 0)
    readonly property real pry: py - (scope.barPos === "top" ? ph * pExtra : 0)
    readonly property real prw: scope.barVert ? pw * (1 + pExtra) : pw
    readonly property real prh: scope.barVert ? ph : ph * (1 + pExtra)
    // Settings (floating, centred). In Caelestia the in-shell Nexus is always
    // a detached popout (bar/popouts/Wrapper.qml detach(), ClipWrapper.qml):
    // the popout's rect leaves the bar for the middle of the screen while it
    // grows into the Nexus, and on closing flies back and slides into the
    // bar. It never inflates in place.
    readonly property real nfw: nexus ? nexus.implicitWidth : 0
    readonly property real nfh: nexus ? nexus.implicitHeight : 0
    // Opened from a popout, it starts as that popout's rect and goes back
    // to the bar and into it on closing.
    property var nOrigin: null
    // The popout whose blob has become Settings: drawn no more, its slide
    // away left to finish unseen.
    property bool pHandoff: false
    function handOffPopout() {
      if (!pVis || pOff > 0.5 || scope.popout === "" || pDetachWanted) return
      nOrigin = [prx, pry, prw, prh]
      pHandoff = true
    }
    // The popout's rect slid all the way behind the bar.
    readonly property var nOriginAway: !nOrigin ? null
      : scope.barPos === "left" ? [nOrigin[0] - pw - 5 - hideExtra(ax), nOrigin[1], nOrigin[2], nOrigin[3]]
      : scope.barPos === "right" ? [nOrigin[0] + pw + 5 + hideExtra(rightInset), nOrigin[1], nOrigin[2], nOrigin[3]]
      : scope.barPos === "top" ? [nOrigin[0], nOrigin[1] - ph - 5 - hideExtra(ay), nOrigin[2], nOrigin[3]]
      : [nOrigin[0], nOrigin[1] + ph + 5 + hideExtra(bottomInset), nOrigin[2], nOrigin[3]]
    // Opened any other way (shortcut, IPC, utilities, the launcher): as if
    // detached from a popout in the middle of the bar, that is, from a
    // popout-sized rect behind the bar's edge (Caelestia's ClipWrapper
    // offsetScale 1), which it also goes back behind.
    readonly property real n0w: Math.round(nfw * 0.25)
    readonly property real n0h: Math.round(nfh * 0.4)
    readonly property var nBarOrigin: scope.barPos === "left" ? [ax - n0w - 5 - hideExtra(ax), ay + Math.round((ah - n0h) / 2), n0w, n0h]
      : scope.barPos === "right" ? [ax + aw + 5 + hideExtra(rightInset), ay + Math.round((ah - n0h) / 2), n0w, n0h]
      : scope.barPos === "top" ? [ax + Math.round((aw - n0w) / 2), ay - n0h - 5 - hideExtra(ay), n0w, n0h]
      : [ax + Math.round((aw - n0w) / 2), ay + ah + 5 + hideExtra(bottomInset), n0w, n0h]
    readonly property var nFrom: nOrigin ? (scope.settings ? nOrigin : nOriginAway) : nBarOrigin
    function nLerp(a, b) { return a + (b - a) * (1 - nOff) }
    readonly property real nw: nLerp(nFrom[2], nfw)
    readonly property real nh: nLerp(nFrom[3], nfh)
    readonly property real nx: nLerp(nFrom[0], ax + Math.round((aw - nfw) / 2))
    readonly property real ny: nLerp(nFrom[1], ay + Math.round((ah - nfh) / 2))
    // Caelestia's Comp: the Nexus fades in (default effects) as soon as it
    // is loaded, while the panel is still on its way, and out as it leaves.
    property real nFade: scope.settings ? 1 : 0
    Behavior on nFade { Anim { type: "effects" } }
    onNVisChanged: if (!nVis && !scope.settings) nOrigin = null
    onPOffChanged: if (pOff >= 1) pHandoff = false
    // Overview. Floating (the middle, or a detached top/bottom), it grows
    // out of its own centre to its full size, Settings' motion with the
    // origin on the overview instead of the bar: a grid spanning workspaces
    // 3 to 7 starts at 5. Attached to the top or bottom (Settings › Panels ›
    // Overview › Position) it slides out of that frame edge at full size,
    // as the dashboard and launcher do.
    readonly property string oPos: scope.cfg.overview.position
    // Detached, a top/bottom overview floats like the middle one, a gap off
    // its frame edge, instead of growing out of it.
    readonly property bool oAttached: oPos !== "middle" && !scope.cfg.overview.detached
    readonly property real oGap: oAttached ? 0 : scope.cfg.overview.gap
    readonly property real ofw: overviewContent ? overviewContent.implicitWidth : 0
    readonly property real ofh: overviewContent ? overviewContent.implicitHeight : 0
    // Where it sits open.
    readonly property real oTx: ax + Math.round((aw - ofw) / 2)
    readonly property real oTy: oPos === "top" ? ay + oGap : oPos === "bottom" ? ay + ah - ofh - oGap : ay + Math.round((ah - ofh) / 2)
    // Floating: a rect a quarter as wide and 40% as tall, centred on it.
    readonly property real o0w: Math.round(ofw * 0.25)
    readonly property real o0h: Math.round(ofh * 0.4)
    function oLerp(a, b) { return a + (b - a) * (1 - oOff) }
    readonly property real ow: oAttached ? ofw : oLerp(o0w, ofw)
    readonly property real oh: oAttached ? ofh : oLerp(o0h, ofh)
    readonly property real ox: oAttached ? oTx : oTx + Math.round((ofw - ow) / 2)
    readonly property real oy: !oAttached ? oTy + Math.round((ofh - oh) / 2)
      : oPos === "top" ? ay + (-ofh - 5 - hideExtra(ay)) * oS : ay + ah - ofh + (ofh + 5 + hideExtra(bottomInset)) * oS
    // Floating, Settings' fade (in as soon as it loads, out as it leaves);
    // attached, the dashboard's (with its slide).
    property real oFade: scope.overview ? 1 : 0
    Behavior on oFade { Anim { type: "effects" } }
    readonly property real oOpacity: oAttached ? Math.max(0, 1 - oOff) : oFade
    // Sidebar (top right, above utilities)
    readonly property real sbw: Tk.sizes.sidebarWidth
    readonly property real sbx: sideX(sbw, sbS)
    readonly property var sbSplit: IslandMath.sidebarSplit(ay, ah, uy, uh, uOff, scope.flipV, Tk.islandGap)
    readonly property real sby: sbSplit.y
    // Anchored to the utilities' top edge, as Caelestia's Sidebar.Wrapper.
    readonly property real sbh: sbSplit.h
    // Utilities (bottom right), sliding up out of the bottom edge like
    // Caelestia's Utilities.Wrapper. While the sidebar is open it takes the
    // sidebar's visible width, so the two drawers share one straight side.
    property real sbLerp: scope.sidebar ? 1 : 0
    Behavior on sbLerp {
      Anim {
        duration: Tk.durations.defaultSpatial / 2
        easing.bezierCurve: scope.sidebar ? Tk.curves.standardAccel : Tk.curves.standardDecel
      }
    }
    // The sidebar's width including its overshoot, widened by half its
    // horizontal stretch while it deforms (ContentWindow.qml
    // utilities.horizontalStretch).
    readonly property real uHStretch: (sbDeform.m00 - 1) / 2 + 1
    readonly property real uw: sbw * (1 - sbOff) * uHStretch * sbLerp + Tk.sizes.utilitiesWidth * (1 - sbLerp)
    readonly property real uh: (util && util.implicitHeight > 0) ? util.implicitHeight : Tk.px(450)
    readonly property real ux: scope.mirror ? ax : ax + aw - uw
    readonly property real uy: scope.flipV ? ay - (uh + 5 + hideExtra(ay)) * uS : ay + ah - uh + (uh + 5 + hideExtra(bottomInset)) * uS
    // The part of it the panel area shows.
    readonly property real uMaskY: scope.flipV ? Math.max(ay, uy) : uy
    readonly property real uMaskH: scope.flipV ? Math.max(0, uy + uh - uMaskY) : Math.max(0, ay + ah - uy)
    // The sidebar's shader rect: 2px over the utilities so the join never
    // shows a seam (dropped with islands), and taller by its vertical squash
    // so a deformed sidebar still reaches them.
    readonly property real sbRectH: sbh / Math.max(0.5, sbDeform.m11) + (Tk.islands ? 0 : 2)
    readonly property real sbRectY: scope.flipV ? sby + sbh - sbRectH : sby
    // Caelestia's PanelBg: the corners they share square up over the last
    // 30% of the sidebar's slide, and their fillet is dropped once it is
    // within 8% of in place.
    // Toasts (Caelestia Panels.qml): beside the sidebar, above utilities --
    // at the bottom of the area while the sidebar is out, or when a bottom
    // bar has put utilities at the top.
    readonly property real tw: toastsView.implicitWidth
    readonly property real th: toastsView.implicitHeight
    readonly property real tEdge: scope.mirror ? Math.max(ax, sbx + sbw) : Math.min(ax + aw, sbx)
    readonly property real tBottom: sbVis || scope.flipV ? ay + ah : Math.min(ay + ah, uy)
    readonly property real tx: scope.mirror ? tEdge + Tk.padding.medium : tEdge - Tk.padding.medium - tw
    readonly property real ty: tBottom - Tk.padding.medium - th
    readonly property real joinRound: Math.max(0, Math.min(1, sbOff / 0.3))
    readonly property bool joinExcluded: sbOff <= 0.08

    // ------------------------------------------------------ input mask

    property list<Region> barMaskRegions: []
    Instantiator {
      id: barMaskInst
      model: win.barIslandRects.length
      delegate: Region {
        required property int index
        readonly property var r: win.barIslandRects[index] && !win.modal && win.barShown
          ? IslandMath.toEdges(win.barIslandRects[index], [scope.barPos], win.width, win.height) : [0, 0, 0, 0]
        intersection: Intersection.Subtract
        x: r[0]; y: r[1]; width: r[2]; height: r[3]
      }
      onObjectAdded: win.rebuildBarMaskRegions(null)
      onObjectRemoved: (i, obj) => win.rebuildBarMaskRegions(obj)
    }
    // Floating, what the pointer opens from a screen edge takes input from that
    // edge on: over a gap that let it through, the pointer would leave the
    // window on its way in, which closes it. Empty with islands off.
    function edgeRect(shown, rect, edges) {
      return Tk.islands && shown && !win.modal ? IslandMath.toEdges(rect, edges, win.width, win.height) : [0, 0, 0, 0]
    }
    readonly property string sideName: scope.mirror ? "left" : "right"
    readonly property var dashEdge: edgeRect(dVis, [dx, dBaseY, dw, dy + dh - dBaseY], ["top"])
    readonly property var osdEdgeRect: edgeRect(osdVis, [osdMaskX, osdY, osdMaskW, osdH], [sideName])
    readonly property var utilEdge: edgeRect(uVis, [ux, uMaskY, uw, uMaskH], [sideName, scope.flipV ? "top" : "bottom"])
    // An auto-hiding bar holds its whole strip while it is out, gaps included.
    readonly property var stripEdge: Tk.islands && !scope.cfg.bar.persistent && barShown && !win.modal
      ? IslandMath.barStrip(scope.barPos, Tk.barZone, win.width, win.height) : [0, 0, 0, 0]
    component EdgeRegion: Region {
      required property var r
      intersection: Intersection.Subtract
      x: r[0]; y: r[1]; width: r[2]; height: r[3]
    }
    function rebuildBarMaskRegions(exclude) {
      const out = []
      for (let i = 0; i < barMaskInst.count; i++) {
        const it = barMaskInst.objectAt(i)
        if (it && it !== exclude) out.push(it)
      }
      win.barMaskRegions = out
    }

    mask: Region {
      // While settings are open the whole screen takes input (click outside closes).
      x: win.fs >= 1 || win.modal ? 0 : Tk.islands ? 2 : win.ax
      y: win.fs >= 1 || win.modal ? 0 : Tk.islands ? 2 : win.ay
      width: win.fs >= 1 || win.modal ? win.width : Tk.islands ? Math.max(0, win.width - 4) : win.aw
      height: win.fs >= 1 || win.modal ? win.height : Tk.islands ? Math.max(0, win.height - 4) : win.ah
      intersection: win.modal ? Intersection.Combine : Intersection.Xor
      regions: [dashR, launchR, cpR, sessR, popR, utilR, sbR, osdR, notchR, toastR, notifR, dashEdgeR, osdEdgeR, utilEdgeR, stripR].concat(win.barMaskRegions)
      readonly property Region dashEdgeR: EdgeRegion { r: win.dashEdge }
      readonly property Region osdEdgeR: EdgeRegion { r: win.osdEdgeRect }
      readonly property Region utilEdgeR: EdgeRegion { r: win.utilEdge }
      readonly property Region stripR: EdgeRegion { r: win.stripEdge }
      readonly property Region dashR: Region { intersection: Intersection.Subtract; x: win.dx; y: win.dBaseY; width: win.dVis && !win.modal ? win.dw : 0; height: win.dVis ? Math.max(0, win.dy + win.dh - win.dBaseY) : 0 }
      readonly property Region launchR: Region { intersection: Intersection.Subtract; x: win.lx; y: win.ly; width: win.lVis && !win.modal ? win.lw : 0; height: win.lVis ? Math.max(0, win.ay + win.ah - win.ly) : 0 }
      readonly property Region cpR: Region { intersection: Intersection.Subtract; x: win.cpx; y: win.cpy; width: win.cpVis && !win.modal ? win.cpw : 0; height: win.cpVis ? Math.max(0, win.ay + win.ah - win.cpy) : 0 }
      readonly property Region sessR: Region { intersection: Intersection.Subtract; x: win.sMaskX; y: win.sy; width: win.sVis && !win.modal ? win.sMaskW : 0; height: win.sVis ? win.sh : 0 }
      readonly property Region popR: Region {
        intersection: Intersection.Subtract
        x: win.pcx - (scope.barPos === "left" ? win.pGapBridge : 0)
        y: win.pcy - (scope.barPos === "top" ? win.pGapBridge : 0)
        width: win.pVis && !win.modal ? win.pcw + (scope.barVert ? win.pGapBridge : 0) : 0
        height: win.pVis ? win.pch + (scope.barVert ? 0 : win.pGapBridge) : 0
      }
      readonly property Region utilR: Region { intersection: Intersection.Subtract; x: win.ux; y: win.uMaskY; width: win.uVis && !win.modal ? Math.max(0, win.uw) : 0; height: win.uVis ? win.uMaskH : 0 }
      readonly property Region sbR: Region { intersection: Intersection.Subtract; x: win.sideMaskX(win.sbx); y: win.sby; width: win.sbVis && !win.modal ? win.sideMaskW(win.sbx, win.sbw) : 0; height: win.sbVis ? win.sbh : 0 }
      readonly property Region osdR: Region { intersection: Intersection.Subtract; x: win.osdMaskX; y: win.osdY; width: win.osdVis && !win.modal ? win.osdMaskW : 0; height: win.osdVis ? win.osdH : 0 }
      readonly property Region notchR: Region { intersection: Intersection.Subtract; x: win.notchX; y: win.notchBaseY; width: win.notchVis && !win.modal ? win.notchW : 0; height: win.notchVis ? Math.max(0, win.notchY + win.notchH - win.notchBaseY) : 0 }
      readonly property Region notifR: Region {
        intersection: Intersection.Subtract
        x: notifDrawer.x + notifClip.x
        y: notifDrawer.y + notifClip.y
        width: win.notifRect && !win.modal ? notifClip.width : 0
        height: notifClip.height
      }
      readonly property Region toastR: Region { intersection: Intersection.Subtract; x: win.tx; y: win.ty; width: win.th > 0 && !win.modal && !scope.hasFullscreen ? win.tw : 0; height: win.th }
    }

    // Hyprland hands the keyboard to a window on the workspace you switch to,
    // and to *nothing at all* when that workspace is empty -- an OnDemand
    // layer surface is not offered it back, so the panel that asked for the
    // switch stops receiving keys. Taking the grab again puts the keyboard
    // back on this window; the overview asks for that after every switch.
    property bool focusPrimed: true
    function primeFocus() {
      focusPrimed = false
      primeTimer.restart()
      primeSettle.restart()
    }
    // The prime's switch from Exclusive to OnDemand clears the focus grab,
    // which would close the popout it was opening; for a moment after a
    // keyboard open, a cleared grab is taken again instead.
    Timer {
      id: primeSettle
      interval: 400
    }
    Timer {
      id: primeTimer
      interval: 120
      onTriggered: {
        win.focusPrimed = true
        Qt.callLater(() => scope.popout !== "" ? pop.forceActiveFocus() : scope.barFocus ? bar.takeKeys()
          : scope.drawerKeys && !(scope.dashTyping && scope.dash.takeFocus()) ? drawerKeyItem.forceActiveFocus() : null)
      }
    }

    property bool regrabbing: false
    function regrab() {
      regrabTimer.restart()
    }
    Timer {
      id: regrabTimer
      interval: 50
      onTriggered: {
        win.regrabbing = true
        grab.active = false
        grab.active = Qt.binding(() => win.grabWanted)
        win.regrabbing = false
        if (scope.overview && overviewContent) overviewContent.forceActiveFocus()
        else if (scope.barFocus && scope.popout === "") bar.takeKeys()
      }
    }
    readonly property bool grabWanted: scope.barFocus || scope.launcher || scope.session || scope.settings || scope.overview || scope.sidebar || (scope.utilities && scope.utilShortcut) || (scope.dashboard && scope.dashShortcut) || scope.popoutSticky
    HyprlandFocusGrab {
      id: grab
      windows: [win]
      active: win.grabWanted
      onCleared: {
        if (win.regrabbing) return
        if (scope.overview || primeSettle.running || wsSettle.running) {
          regrabTimer.restart()
        } else {
          scope.closeAll()
        }
      }
    }

    // Holds the keyboard for the dashboard / sidebar / utilities cursor.
    Item {
      id: drawerKeyItem
      Keys.onPressed: e => scope.drawerKey(e)
      Keys.onReleased: e => { if (scope.dinoGame) scope.dinoGame.keyUp(e) }
    }

    // ---------------------------------------------------- scrim
    Rectangle {
      anchors.fill: parent
      color: Colours.m3scrim
      // None behind see-through Settings: Hyprland blurs whatever this
      // surface paints over its alpha floor, so a scrim frosted the whole
      // screen. The fork's Settings is a window over a clear desktop.
      opacity: 0.5 * Math.max(Colours.transparent && !Colours.glass ? 0 : 1 - win.nOff, 1 - win.oOff, Math.min(1, win.pDet))
      visible: opacity > 0
    }

    // ------------------------------------------------------- jelly
    // Caelestia's BlobRect deformation (ContentWindow.qml PanelBg
    // deformAmount): each drawer stretches along its motion and wobbles once
    // as it settles; the same matrix is applied to its content below.
    BlobDeform { id: dashDeform; extra: Tk.islands ? 0 : dLiq.neck; amount: 0.1; cx: win.dx + win.dw / 2; cy: win.dy + win.dh / 2 }
    BlobDeform { id: launchDeform; extra: Tk.islands ? 0 : lLiq.neck; amount: 0.1; cx: win.lx + win.lw / 2; cy: win.ly + win.lh / 2 }
    BlobDeform { id: cpDeform; extra: Tk.islands ? 0 : cpLiq.neck; amount: 0.1; cx: win.cpx + win.cpw / 2; cy: win.cpy + win.cph / 2 }
    BlobDeform { id: sessDeform; extra: Tk.islands ? 0 : sLiq.neck; amount: 0.2; cx: win.sx + win.sw / 2; cy: win.sy + win.sh / 2 }
    BlobDeform {
      id: popDeform
      extra: Tk.islands ? 0 : pLiq.neck + pDetach.thread
      amount: win.pDetachWanted ? 0.05 : scope.popout !== "" ? 0.15 : 0.1
      cx: win.prx + win.prw / 2
      cy: win.pry + win.prh / 2
    }
    BlobDeform { id: nDeform; extra: Tk.islands ? 0 : nLiq.neck + nDetach.thread; amount: 0.05; cx: win.nx + win.nw / 2; cy: win.ny + win.nh / 2 }
    BlobDeform { id: oDeform; extra: Tk.islands ? 0 : oLiq.neck; amount: win.oAttached ? 0.1 : 0.05; cx: win.ox + win.ow / 2; cy: win.oy + win.oh / 2 }
    BlobDeform { id: sbDeform; extra: Tk.islands ? 0 : sbLiq.neck; amount: 0.03; cx: win.sbx + win.sbw / 2; cy: win.sbRectY + win.sbRectH / 2 }
    BlobDeform { id: utilDeform; extra: Tk.islands ? 0 : uLiq.neck; amount: win.sbVis ? 0.1 : 0.15; cx: win.ux + win.uw / 2; cy: win.uy + win.uh / 2 }
    BlobDeform {
      id: notifDeform
      amount: scope.floatingNotifs ? 0 : 0.15
      cx: notifDrawer.x + notifDrawer.width / 2
      cy: notifDrawer.y + notifDrawer.height / 2
    }
    BlobDeform { id: osdDeform; extra: Tk.islands ? 0 : osdLiq.neck; amount: 0.25; cx: win.osdX + win.osdW / 2; cy: win.osdY + win.osdH / 2 }

    // The fork's ContentWindow.qml notchBg: far looser than the drawers.
    BlobDeform { id: notchDeform; amount: notch.shown ? 0.42 : 0.1; cx: win.notchX + win.notchW / 2; cy: win.notchY + win.notchH / 2 }

    // ------------------------------------------------------ liquid
    // Settings › Motion (core/Liquid.qml), Omacale's own: each
    // drawer's spring and the shape it gives the drawer's rect, Vitreus's
    // necks and drops. Inactive, they are not read and every drawer is
    // Caelestia's. The sidebar keeps its shape (its side is shared with
    // utilities), and so do utilities while it holds them; the floating
    // ones (Settings, the overview) already grow, so they don't drop.
    readonly property string sideEdge: scope.mirror ? "left" : "right"
    LiquidDrawer { id: dLiq; name: "dashboard"; open: win.dOpen; edge: "top"; canDrop: true; bury: Tk.frameBorder }
    LiquidDrawer { id: lLiq; name: "launcher"; open: win.lOpen; edge: "bottom"; canDrop: true; bury: Tk.frameBorder }
    LiquidDrawer { id: cpLiq; name: "launcher"; open: win.cpOpen; edge: "bottom"; canDrop: true; bury: Tk.frameBorder }
    LiquidDrawer { id: sLiq; name: "session"; open: win.sOpen; edge: win.sideEdge; canDrop: true; bury: Tk.frameBorder }
    LiquidDrawer { id: pLiq; name: "popouts"; open: win.pOpen; edge: scope.barPos; canDrop: !win.pDetachWanted; bury: Tk.frameBorder }
    LiquidDrawer { id: nLiq; name: "settings"; open: win.nOpen; edge: "none"; slow: scope.settings ? 1.3 : 1; bury: Tk.frameBorder }
    LiquidDrawer { id: oLiq; name: "overview"; open: win.oOpen; edge: win.oAttached ? win.oPos : "none"; slow: scope.overview && !win.oAttached ? 1.3 : 1; bury: Tk.frameBorder }
    LiquidDrawer { id: sbLiq; name: "sidebar"; open: win.sbOpen; edge: win.sideEdge; bury: Tk.frameBorder }
    LiquidDrawer { id: uLiq; name: "utilities"; open: win.uOpen; edge: scope.flipV ? "top" : "bottom"; bury: Tk.frameBorder }
    LiquidDrawer { id: osdLiq; name: "osd"; open: win.osdOpen; edge: win.sideEdge; canDrop: true; bury: Tk.frameBorder }
    // morph: each drawer's content intro (core/Morph.qml). Inactive,
    // its fade and scale are 1 and its rise 0.
    MorphDrawer { id: dMorph; open: win.dOpen }
    MorphDrawer { id: lMorph; open: win.lOpen }
    MorphDrawer { id: cpMorph; open: win.cpOpen }
    MorphDrawer { id: sMorph; open: win.sOpen }
    MorphDrawer { id: pMorph; open: win.pOpen }
    MorphDrawer { id: nMorph; open: win.nOpen }
    MorphDrawer { id: oMorph; open: win.oOpen }
    MorphDrawer { id: sbMorph; open: win.sbOpen }
    MorphDrawer { id: uMorph; open: win.uOpen }
    MorphDrawer { id: osdMorph; open: win.osdOpen }
    // The neck break: the window info popout leaving the bar for the middle,
    // and Settings leaving the bar (or the popout it was opened from).
    LiquidDetach {
      id: pDetach
      active: !Tk.islands && pLiq.active
      t: Math.max(0, Math.min(1, win.pDet))
      edge: scope.barPos
      ex: scope.barVert ? (scope.barPos === "left" ? win.ax : win.ax + win.aw) : win.pa + win.pwTarget / 2
      ey: scope.barVert ? win.pa + win.phTarget / 2 : (scope.barPos === "top" ? win.ay : win.ay + win.ah)
    }
    LiquidDetach {
      id: nDetach
      active: !Tk.islands && nLiq.active
      t: Math.max(0, Math.min(1, 1 - win.nOff))
      edge: scope.barPos
      readonly property var from: win.nFrom
      ex: scope.barVert ? (scope.barPos === "left" ? win.ax : win.ax + win.aw) : from[0] + from[2] / 2
      ey: scope.barVert ? from[1] + from[3] / 2 : (scope.barPos === "top" ? win.ay : win.ay + win.ah)
    }
    // The drawers' rects as drawn (r0..r11, see BlobSurface below).
    readonly property var dRect: dVis ? morphSw.rect("dashboard", dLiq.rect([dx, dy, dw, dh])) : null
    readonly property var lRect: lVis ? morphSw.rect("launcher", lLiq.rect([lx, ly, lw, lh])) : null
    readonly property var sRect: sVis ? morphSw.rect("session", sLiq.rect([sx, sy, sw, sh])) : null
    readonly property var pRect: pVis && !pHandoff ? morphSw.rect("popout", pLiq.rect([prx, pry, prw, prh])) : null
    readonly property var nRect: nVis ? morphSw.rect("settings", nLiq.rect([nx, ny, nw, nh])) : null
    readonly property var uRect: !uVis ? null : morphSw.rect("utilities", sbVis ? [ux, uy, uw, uh] : uLiq.rect([ux, uy, uw, uh]))
    // The sidebar's overshoot as width, out from its wall (utilities follow
    // it through uw).
    readonly property real sbOver: sbLiq.active ? sbw * Math.max(0, -sbOff) : 0
    readonly property var sbRect: sbVis ? morphSw.rect("sidebar", [scope.mirror ? sbx : sbx - sbOver, sbRectY, sbw + sbOver, sbRectH]) : null
    readonly property var oRect: oVis ? morphSw.rect("overview", oLiq.rect([ox, oy, ow, oh])) : null
    readonly property var cpRect: cpVis ? cpLiq.rect([cpx, cpy, cpw, cph]) : null
    readonly property var osdRect: osdVis ? osdLiq.rect([osdX, osdY, osdW, osdH]) : null

    readonly property var notifRect: notifDrawer.visible
      ? [notifDrawer.x, notifDrawer.y, notifDrawer.width, notifDrawer.height] : null
    readonly property var notchRect: notchVis ? [notchX, notchY, notchW, notchH] : null

    // Morph motion's panel switch (see morphChanged): the panel left, as it
    // is drawn now, and the panels a name stands for.
    MorphSwitch { id: morphSw }
    function morphRectOf(n) {
      if (n === "sidebar") {
        if (!sbRect) return uRect
        if (!uRect) return sbRect
        const x = Math.min(sbRect[0], uRect[0]), y = Math.min(sbRect[1], uRect[1])
        return [x, y, Math.max(sbRect[0] + sbRect[2], uRect[0] + uRect[2]) - x, Math.max(sbRect[1] + sbRect[3], uRect[1] + uRect[3]) - y]
      }
      return ({ dashboard: dRect, launcher: lRect, session: sRect, settings: nRect, overview: oRect, popout: pRect,
        utilities: sbVis ? null : uRect })[n] || null
    }
    // The clipboard preview leaves with the launcher, but isn't opened with it.
    function morphNames(n, opening) { return n === "sidebar" ? ["sidebar", "utilities"] : n === "launcher" && !opening ? ["launcher", "clipboard"] : [n] }
    // Where a panel's content sits, for MorphSwitch.shiftX/shiftY.
    function morphFinal(n) {
      return ({ dashboard: [dx, dy, dw, dh], launcher: [lx, ly, lw, lh], session: [sx, sy, sw, sh], settings: [nx, ny, nw, nh],
        overview: [ox, oy, ow, oh], sidebar: [sbx, sby, sbw, sbh], utilities: [ux, uy, uw, uh], popout: [prx, pry, prw, prh] })[n]
    }

    // What the glass's bevel bends (Glass.lens): the wallpaper and this
    // screen's windows, rebuilt; live only while a drawer is open.
    readonly property bool anyDrawer: !!(dRect || lRect || sRect || pRect || nRect || uRect || sbRect || oRect || cpRect || osdRect || notifRect)
    Loader {
      id: glassBackdrop
      anchors.fill: parent
      active: Glass.lens
      sourceComponent: GlassBackdrop {
        screen: scope.screen
        live: win.anyDrawer && !scope.hasFullscreen
        frost: Glass.frostPx
      }
    }

    // The frame and drawers as drawn, for the glass cards to bend
    // (GlassCard, Glass.nested): the background below rendered once to a
    // texture, which is then what the window shows.
    property Item glassSurface: Glass.nested ? glassBody : null
    // Each drawer's motion energy (Glass.motion), for the blob's lens.
    GlassMotion {
      id: drawerMotion
      enabled: Glass.motion
      rects: [win.dRect, win.lRect, win.sRect, win.pRect, win.nRect,
              win.uRect, win.sbRect, win.oRect, win.cpRect, win.osdRect, win.notchRect, win.notifRect]
    }

    // ---------------------------------------------------- background
    Item {
      id: glassBody
      anchors.fill: parent
      // Caelestia draws the blob opaque and fades the whole layer (and so
      // its shadow) by the surface's alpha. Glass is translucent in the
      // shader, and draws its own shadow round the shape only (one under
      // the glass would show through it).
      opacity: Glass.enabled ? 1 : Colours.m3surface.a
      // Only when there is a shadow to draw, or glass cards to bend it
      // (glassSurface). The layer is a screen-sized texture that the frame
      // shader renders into and MultiEffect then blurs; with shadows off
      // that whole round trip produced the same pixels the shader can write
      // straight to the window. Glass draws its own shadow: no effect then.
      layer.enabled: (scope.cfg.appearance.shadow && !Glass.enabled) || Glass.nested
      layer.effect: Glass.enabled ? null : shadowEffect
      property Component shadowEffect: MultiEffect {
        shadowEnabled: true
        blurMax: 15
        shadowColor: Qt.alpha(Colours.m3shadow, 0.7 * Math.max(0, 1 - win.fs))
      }

      // MultiEffect pads the layer's source rect for its shadow and leaves it so:
      // glass turned on while running was drawn squeezed towards the middle.
      Connections {
        target: Glass
        function onEnabledChanged() { if (Glass.enabled) Qt.callLater(() => glassBody.layer.sourceRect = Qt.rect(0, 0, 0, 0)) }
      }

      BarIslands {
        anchors.fill: parent
        rects: win.barIslandRects
        color: mainBlob.color
        radius: Math.min(Tk.rounding.extraLarge, Tk.barWidth / 2)
        glassA: mainBlob.glassA
        glassB: mainBlob.glassB
        glassC: mainBlob.glassC
        glassD: mainBlob.glassD
        pointer: mainBlob.pointer
        backdrop: mainBlob.backdrop
        frosted: mainBlob.frosted
      }

      BlobSurface {
        id: mainBlob
        anchors.fill: parent
        framed: !Tk.islands
        smoothing: Tk.islands ? 1.5 : Tk.smoothing
        hole: Qt.rect(win.ax, win.ay, win.aw, win.ah)
        frameRadius: Tk.borderRounding * (1 - win.fs)
        color: Qt.alpha(Colours.m3surface, 1)
        Behavior on color { CAnim {} }
        glassA: Glass.a
        glassB: Glass.b
        glassC: glassBackdrop.item ? Glass.c : Qt.vector4d(0, Glass.c.y, Glass.c.z, Glass.c.w)
        glassD: Glass.d
        motion: drawerMotion.values
        backdrop: glassBackdrop.item ? glassBackdrop.item.texture : noBackdrop
        frosted: glassBackdrop.item ? glassBackdrop.item.frosted : noBackdrop
        Image { id: noBackdrop; visible: false }
        // Only bound while the light follows it, so the pointer moving
        // doesn't redraw the frame otherwise.
        pointer: Glass.pointer ? Qt.vector2d(interactions.mouseX, interactions.mouseY) : Qt.vector2d(0, 0)

        // r0 dashboard, r1 launcher, r2 session, r3 popout, r4 settings,
        // r5 utilities, r6 sidebar, r7 overview, r8 clipboard preview, r9 OSD,
        // r10 notch, r11 notifications.
        rects: [win.dRect, win.lRect, win.sRect, win.pRect, win.nRect,
                win.uRect, win.sbRect, win.oRect, win.cpRect, win.osdRect, win.notchRect, win.notifRect]
        deforms: [dashDeform.vec, launchDeform.vec, sessDeform.vec, popDeform.vec, nDeform.vec,
                  utilDeform.vec, sbDeform.vec, oDeform.vec, cpDeform.vec, osdDeform.vec, notchDeform.vec, notifDeform.vec]
        // The corner the sidebar and utilities share flattens as the sidebar
        // comes in (its left side; the right, with a right-hand bar; the
        // utilities' bottom and the sidebar's top, with a bottom bar).
        readonly property real jr: win.joinRound * Tk.rounding.extraLarge
        // Liquid, a drawer is round as a drop at first and squares up as it
        // grows (LiquidDrawer.corner; -1 when off).
        readonly property real uRound: win.sbVis ? -1 : uLiq.corner(win.uRect, radius)
        // Caelestia PR #2149 ContentWindow.qml: the popout's corners are
        // concentric with the cards inside it (card radius + popout padding);
        // detached (the window info panel) it keeps the drawers' radius.
        readonly property real pRound: Tk.rounding.extraLarge + Tk.padding.large * (1 - Math.min(1, Math.max(0, win.pDet)))
        readonly property real pCornerLiq: pLiq.corner(win.pRect, pRound)
        readonly property real pCorner: pCornerLiq !== -1 ? pCornerLiq : pRound
        corners: [dLiq.corner(win.dRect, radius), lLiq.corner(win.lRect, radius), sLiq.corner(win.sRect, radius),
          pCorner, nLiq.corner(win.nRect, radius),
          uRound >= 0 ? uRound : Tk.islands ? -1 : scope.flipV ? [-1, -1, jr, -1] : scope.mirror ? [jr, -1, -1, -1] : [-1, -1, -1, jr],
          Tk.islands ? -1 : scope.flipV ? [-1, -1, -1, jr] : scope.mirror ? [-1, jr, -1, -1] : [-1, -1, jr, -1],
          oLiq.corner(win.oRect, radius), cpLiq.corner(win.cpRect, radius), osdLiq.corner(win.osdRect, radius), -1, -1]
        bumps: pDetach.showing ? pDetach.bumps : nDetach.bumps
        // The clipboard preview is its own panel beside the launcher, as
        // Caelestia PR #1298 draws it, not a bulge of it.
        excluded: !Tk.islands && win.joinExcluded ? [[1, 8], [5, 6]] : [[1, 8]]
      }
    }

    // ---------------------------------------------------- interactions
    MouseArea {
      id: interactions
      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: win.fs > 0 ? Qt.NoButton : Qt.AllButtons
      property point dragStart

      // How far a point is from the bar's screen edge, and where it is along
      // the bar: the two axes the bar's hit tests work in.
      function barDepth(x, y) {
        return scope.barPos === "left" ? x : scope.barPos === "right" ? win.width - x : scope.barPos === "top" ? y : win.height - y
      }
      function barAlong(x, y) { return scope.barVert ? y : x }
      function onBar(x, y) {
        if (!Tk.islands) return barDepth(x, y) < win.bw
        if (!bar.visible || scope.barOff) return false
        return IslandMath.pointInBarIsland(x, y, win.barIslandRects, scope.barPos, win.width, win.height)
      }
      // A popout, and the bar between it and its edge.
      function inPopout(x, y) {
        const r = Tk.borderRounding
        const inX = x >= win.px - r && x <= win.px + win.pw + r
        const inY = y >= win.py - r && y <= win.py + win.ph + r
        if (scope.barPos === "left") return x < win.px + win.pw + r && inY
        if (scope.barPos === "right") return x > win.px - r && inY
        if (scope.barPos === "top") return y < win.py + win.ph + r && inX
        return y > win.py - r && inX
      }
      // Caelestia inBottomPanel(utilities, isCorner = true), measured from the
      // panel area's bottom edge.
      // The utilities' hover corner: the bottom of the panel area, or its top
      // when a bottom bar has put them there.
      function inBottomUtil(x, y) {
        const visibleH = win.uh * (1 - win.uOff)
        const inX = x >= win.ux - Tk.borderRounding && x <= win.ux + win.uw + Tk.borderRounding
        if (scope.flipV) return y < win.ay + visibleH + Tk.borderRounding && inX
        return y > win.ay + win.ah - visibleH - Tk.borderRounding && inX
      }
      // The dashboard hovers from the panel area's top edge (below a bar on the
      // top edge, whose own strip belongs to its popouts). With islands, only
      // the 2px strip is free when closed, except where a bar island sits.
      function inTopDash(x, y) {
        const visibleH = win.dh * (1 - win.dOff)
        const inX = x >= win.dx - Tk.borderRounding && x <= win.dx + win.dw + Tk.borderRounding
        if (Tk.islands) {
          if (!inX) return false
          if (win.dVis && visibleH > 0) return y >= 0 && y < Math.max(win.dBaseY + visibleH, 2)
          return y >= 0 && y < 2 && !(scope.barPos === "top" && onBar(x, y))
        }
        const top = scope.barPos === "top" ? win.ay : 0
        return y >= top && y < Math.max(win.ay + visibleH, top + 2) && inX
      }
      // Caelestia inRightPanel(osdWrapper): on the OSD, or -- while it is
      // away -- in the frame's border beside where it comes out.
      function inOsd(x, y) {
        const visibleW = win.osdW * (1 - win.osdOff)
        const inY = y >= win.osdY - Tk.borderRounding && y <= win.osdY + win.osdH + Tk.borderRounding
        if (scope.mirror) return x < Math.max(Tk.islands ? 2 : 0, win.ax, win.osdEdge + visibleW) && inY
        return x > Math.min(Tk.islands ? win.width - 2 : win.width, win.ax + win.aw, win.osdEdge - visibleW) && inY
      }
      // The right-hand drawers' side: is a press or drag at x on it.
      function nearSideEdge(x) {
        return scope.mirror
          ? x < Math.max(win.ax + Tk.borderRounding, Tk.islands ? 2 : 0)
          : x > Math.min(win.ax + win.aw - Tk.borderRounding, Tk.islands ? win.width - 2 : win.width)
      }
      // A drag's distance toward the middle of the screen from the right-hand
      // drawers' edge (away from it, with a right-hand bar).
      function sideInward(dx) { return scope.mirror ? dx : -dx }

      onPressed: e => {
        dragStart = Qt.point(e.x, e.y)
        if (notch.cfg.expandMode === "click" && notch.hasControls && !win.modal && inNotch(e.x, e.y, 0)) notch.expanded = !notch.expanded
        if ((scope.popout === "appgroup" || scope.popout === "appmenu") && !inPopout(e.x, e.y) && !onBar(e.x, e.y)) scope.popout = ""
        // A click on the scrim (outside the settings panel) closes it.
        if (scope.settings && !(e.x >= win.nx && e.x <= win.nx + win.nw && e.y >= win.ny && e.y <= win.ny + win.nh)) scope.settings = false
        if (scope.overview && !(e.x >= win.ox && e.x <= win.ox + win.ow && e.y >= win.oy && e.y <= win.oy + win.oh)) scope.overview = false
        if (scope.sidebar && (scope.mirror ? e.x > win.sbx + win.sbw : e.x < win.sbx)) scope.sidebar = false
        if (scope.utilities && !scope.sidebar && ((scope.mirror ? e.x > win.ux + win.uw : e.x < win.ux) || (scope.flipV ? e.y > win.uy + win.uh : e.y < win.uy))) scope.utilities = false
      }
      onContainsMouseChanged: {
        if (containsMouse) return
        if (scope.osdHovered) { scope.osd = false; scope.osdHovered = false }
        notch.expanded = false
        bar.hoverAt(-1, false)
        if (!scope.dashShortcut) scope.dashboard = false
        if (!scope.utilShortcut) scope.utilities = false
        if (!scope.popoutSticky) scope.popout = ""
        scope.barHover = false
      }
      onWheel: e => { if (!scope.barOff && onBar(e.x, e.y)) bar.handleWheel(barAlong(e.x, e.y), e.angleDelta.y) }
      onPositionChanged: e => {
        if (win.fs > 0) return
        // With Settings open the bar's groups (the chevron, the compact tray)
        // still open under the pointer -- Settings › Taskbar is where you try
        // them -- but nothing else reacts: no popouts over the panel, no
        // drawers.
        if (scope.settings) {
          bar.hoverAt(barAlong(e.x, e.y), onBar(e.x, e.y) && win.barProg > 0.5)
          return
        }
        const x = e.x, y = e.y, dx = x - dragStart.x, dy = y - dragStart.y

        // Auto-hiding bar: reveal at the bar's edge, hide once well away.
        if (!scope.cfg.bar.persistent && !scope.barOff) {
          const depth = barDepth(x, y)
          const edge = Tk.islands ? 2 : Math.max(Tk.border, 2)
          if (scope.cfg.bar.showOnHover && depth <= edge) scope.barHover = true
          else if (depth > Tk.barZone + Tk.borderRounding && !(scope.popout !== "" && inPopout(x, y))) scope.barHover = false
          const drag = scope.barPos === "left" ? dx : scope.barPos === "right" ? -dx : scope.barPos === "top" ? dy : -dy
          if (pressed && barDepth(dragStart.x, dragStart.y) <= edge && drag > 20) scope.barHover = true
        }

        // Session: drag in from the right-hand edge.
        if (scope.cfg.session.enabled && pressed && nearSideEdge(dragStart.x) && Math.abs(y - (win.sy + win.sh / 2)) < win.sh / 2 + Tk.borderRounding) {
          if (sideInward(dx) > scope.cfg.session.dragThreshold) {
            if (scope.cfg.session.style === "dial") scope.powerDial = true
            else scope.session = true
          } else if (sideInward(dx) < -scope.cfg.session.dragThreshold) {
            scope.session = false
            scope.powerDial = false
          }
        }
        // Sidebar: drag in from the top of that edge, or drag back out to close
        if ((!scope.cfg.sidebar || scope.cfg.sidebar.enabled) && pressed && !scope.sidebar && nearSideEdge(dragStart.x) && (scope.flipV ? y > win.sy + win.sh : y < win.sy) && sideInward(dx) > 30) {
          scope.sidebar = true
        } else if (pressed && scope.sidebar && (scope.mirror ? dragStart.x <= win.sbx + win.sbw : dragStart.x >= win.sbx) && sideInward(dx) < -40) {
          scope.sidebar = false
          if (scope.utilShortcut) scope.utilities = false
        }
        // Launcher: drag up from the bottom edge.
        if (scope.cfg.launcher.enabled && pressed && dragStart.y > Math.min(win.ay + win.ah - Tk.borderRounding, Tk.islands ? win.height - 2 : win.height) && x >= win.lx - Tk.borderRounding && x <= win.lx + win.lw + Tk.borderRounding) {
          if (dy < -scope.cfg.launcher.dragThreshold) scope.launcher = true
          else if (dy > scope.cfg.launcher.dragThreshold) scope.launcher = false
        }
        updateNotch(x, y)
        // Dashboard: hover the top edge. Under a bar on that edge the strip
        // is part of the notch, which keeps the pointer (the fork's
        // hoveringInlineNotch).
        if (scope.cfg.dashboard.enabled) {
          const onNotch = scope.barPos === "top" && !scope.dashboard && win.notchVis && inNotch(x, y, 0)
          const showDash = scope.cfg.dashboard.showOnHover && inTopDash(x, y) && !onNotch
          if (!scope.dashShortcut) scope.dashboard = showDash
          // Caelestia hands a shortcut-opened dashboard to the pointer once it
          // hovers it -- which also takes the keyboard away. Not mid-way
          // through keyboard navigation: the keys would land in the window
          // behind (a held key kept repeating there).
          else if (showDash && !drawerNav.cursor && !scope.dashTyping) scope.dashShortcut = false
        }

        // OSD: hover the middle of the right-hand edge, while the sidebar is
        // away (Caelestia Interactions.qml). Caelestia sets it on every move;
        // only a change of hover is acted on here, so moving over the bar
        // doesn't throw away the OSD a volume key has just shown.
        if (scope.cfg.osd.enabled && win.sbOff >= 1) {
          const showOsd = inOsd(x, y)
          if (showOsd !== scope.osdHovered) {
            scope.osdHovered = showOsd
            scope.osd = showOsd
          }
        }

        // Utilities: hover the bottom-right corner.
        if (!scope.cfg.utilities || scope.cfg.utilities.enabled) {
          const showUtil = inBottomUtil(x, y)
          if (!scope.utilShortcut) scope.utilities = showUtil
          else if (showUtil && !drawerNav.cursor) scope.utilShortcut = false
        }

        updatePointer(x, y)
      }

      // The fork's Interactions.qml inNotch: on the pill, or within `grace` of
      // it. The frame's border above it opens the dashboard, as everywhere
      // along that edge.
      function inNotch(x, y, grace) {
        return win.notchVis && x >= win.notchX - grace && x <= win.notchX + win.notchW + grace
          && y >= win.notchBaseY && y <= win.notchY + win.notchH + (grace || Tk.padding.small)
      }
      function updateNotch(x, y) {
        if (notch.cfg.expandMode === "hover" && notch.hasControls && inNotch(x, y, 0)) notch.expanded = true
        else if (notch.expanded && !inNotch(x, y, notch.cfg.expandMode === "hover" ? 16 : 24)) notch.expanded = false
      }

      // Bar popouts and the collapsible groups (compact tray, plugin
      // overflow), for a pointer at window coordinates x, y.
      function updatePointer(x, y) {
        const hitBar = onBar(x, y) && win.barProg > 0.5 && x >= 0 && x <= win.width && y >= 0 && y <= win.height
        bar.hoverAt(barAlong(x, y), hitBar)

        if (scope.popoutHeld) return
        if (hitBar) {
          const p = bar.popoutAt(barAlong(x, y))
          if (p) {
            if (p.name === "traymenu") {
              if (scope.popout !== "traymenu" || scope.trayItem !== p.item) { scope.trayItem = p.item; scope.popout = ""; scope.popout = "traymenu" }
            } else scope.popout = p.name
            scope.popoutCenter = p.center
          } else scope.popout = ""
        } else if (!inPopout(x, y)) {
          // Off the bar and out of the popout: the tray menu goes too, so a
          // compact tray doesn't stay open behind it.
          scope.popout = ""
        }
      }

      // The pointer leaving the bar is invisible here: the window's input
      // mask means no event arrives, and Qt keeps hover state (containsMouse
      // never goes false). While a group, the tray menu (whose group folds
      // while the pointer is in the menu) or the notch is open -- and only
      // then -- ask Hyprland where the cursor is; Quickshell has no cursor API.
      readonly property bool pointerWatched: bar.pointerWatched || scope.popout === "traymenu"
      Timer {
        id: pointerPoll
        interval: 350
        repeat: true
        running: interactions.pointerWatched || notch.expanded
        onTriggered: if (!cursorProc.running) cursorProc.running = true
      }
      Process {
        id: cursorProc
        command: ["hyprctl", "cursorpos"]
        stdout: StdioCollector {
          onStreamFinished: {
            const p = String(text).split(",")
            if (p.length < 2 || !scope.screen) return
            const gx = Number(p[0]), gy = Number(p[1])
            if (!isFinite(gx) || !isFinite(gy)) return
            const lx = gx - scope.screen.x, ly = gy - scope.screen.y
            if (interactions.pointerWatched) interactions.updatePointer(lx, ly)
            interactions.updateNotch(lx, ly)
          }
        }
      }

      BarContent {
        id: bar
        // Slides in from its edge with barReach.
        x: scope.barPos === "left" ? win.barReach - Tk.barWidth : scope.barPos === "right" ? win.width - win.barReach : 0
        y: scope.barPos === "top" ? win.barReach - Tk.barWidth : scope.barPos === "bottom" ? win.height - win.barReach : 0
        width: scope.barVert ? Tk.barWidth : win.width
        height: scope.barVert ? win.height : Tk.barWidth
        vertical: scope.barVert
        edge: scope.barPos
        // Slid, never faded, with barReach; gone as soon as it starts to hide
        // (Caelestia's content Loader is active only while the bar should be
        // visible).
        opacity: 1 - win.fs
        visible: opacity > 0 && win.barShown && win.barReach > (Tk.islands ? 0 : Tk.border)
        screen: scope.screen
        host: scope.host
        scope: scope
        keyMode: scope.barFocus
      }

      // ---- tooltip bubble for widgets
      Rectangle {
        id: tooltipBubble
        visible: scope.host.tooltipShown && scope.host.tooltipText !== "" && scope.host.tooltipTarget !== null
        // The target's centre, mapped: hosted widgets are scaled and may be
        // turned, so its (0,0) plus half its height is not its middle.
        readonly property point targetPt: {
          var t = scope.host.tooltipTarget
          if (!t) return Qt.point(0, 0)
          try {
            return t.mapToItem(win.contentItem, t.width / 2, t.height / 2)
          } catch (e) {
            return Qt.point(0, 0)
          }
        }
        // Beside the widget, away from the bar's edge.
        x: scope.barVert
          ? (scope.barPos === "left" ? Tk.barZone + Tk.spacing.small : win.width - Tk.barZone - Tk.spacing.small - width)
          : Math.max(Tk.padding.medium, Math.min(targetPt.x - width / 2, win.width - width - Tk.padding.medium))
        y: scope.barVert
          ? Math.max(Tk.padding.medium, Math.min(targetPt.y - height / 2, win.height - height - Tk.padding.medium))
          : (scope.barPos === "top" ? Tk.barZone + Tk.spacing.small : win.height - Tk.barZone - Tk.spacing.small - height)
        z: 999
        implicitWidth: tipText.implicitWidth + Tk.padding.medium * 2
        implicitHeight: tipText.implicitHeight + Tk.padding.small * 2
        radius: Tk.rounding.small
        color: Colours.m3surfaceContainerHigh
        border.color: Colours.m3outlineVariant
        border.width: 1
        opacity: visible ? 1 : 0
        Behavior on opacity { Anim { type: "effects" } }
        MText {
          id: tipText
          anchors.centerIn: parent
          text: scope.host.tooltipText
          font.pointSize: Tk.body.small
          color: Colours.m3onSurface
        }
      }

      // ---- popout
      Item {
        x: win.pcx
        y: win.pcy
        width: win.pcw
        height: win.pch
        visible: win.pVis
        clip: true
        Item {
          x: win.px - win.pcx
          y: win.py - win.pcy
          width: win.pw
          height: win.ph
          // Caelestia's popout Wrapper fades its content in and out (200ms)
          // while the popout slides.
          opacity: win.pHandoff ? 0 : (pLiq.active ? pLiq.contentOpacity : (1 - win.pOff) * pMorph.fade * morphSw.gate("popout")) * win.pFade
          transform: [
            Matrix4x4 { matrix: popDeform.matrixAt(win.prx + win.prw / 2 - win.px, win.pry + win.prh / 2 - win.py) },
            // Liquid's drop style: the content grows out of the bar with its rect.
            Scale {
              origin.x: scope.barPos === "left" ? 0 : scope.barPos === "right" ? win.pw : win.pw / 2
              origin.y: scope.barPos === "top" ? 0 : scope.barPos === "bottom" ? win.ph : win.ph / 2
              xScale: pLiq.contentScale[0]
              yScale: pLiq.contentScale[1]
            },
            Scale { origin.x: win.pw / 2; origin.y: win.ph / 2; xScale: pMorph.grow; yScale: pMorph.grow },
            Translate { x: morphSw.shiftX("popout", win.morphFinal("popout")); y: pMorph.rise + morphSw.shiftY("popout", win.morphFinal("popout")) }
          ]
          PopoutContent {
            id: pop
            // Centred in the animating popout, as Caelestia's pages are, so
            // a page switch grows and shrinks around the content.
            x: Math.round((win.pw - width) / 2)
            y: Math.round((win.ph - height) / 2)
            width: implicitWidth
            height: implicitHeight
            host: scope.host
            onAppActivated: scope.barFocus = false
            appGroup: scope.appGroup
            appMenuItem: scope.appMenuItem
            trayItem: scope.trayItem
            screen: scope.screen
            open: scope.popout !== ""
            property string lastName: ""
            name: scope.popout !== "" ? scope.popout : lastName
            onNameChanged: if (scope.popout !== "") lastName = scope.popout
            passwordSsid: scope.passwordSsid
            onCloseRequested: scope.popout = ""
            keyMode: scope.popoutKeys
            onTabRequested: d => scope.tabPopout(d)
            onSwitchRequested: (name, arg) => {
              if (name === "appgroup") { scope.appGroup = arg; scope.openPopoutKeys(name); return }
              if (name === "wirelesspassword") scope.passwordSsid = arg
              scope.popout = name
            }
          }
        }
      }

      // ---- notch
      Notch {
        id: notch
        x: win.notchX
        y: win.notchY
        width: win.notchW
        height: win.notchH
        visible: win.notchVis
        opacity: 1 - Math.max(0, win.notchOff)
        transform: Matrix4x4 { matrix: notchDeform.matrixAt(win.notchW / 2, win.notchH / 2) }
        off: win.notchOff
        minCollapsedHeight: win.notchInline ? Tk.barWidth : 0
        monitor: scope.monitor
        blocked: scope.hasFullscreen || scope.dashboard || scope.launcher || scope.overview || scope.settings || win.notchUnderPopout
      }

      // ---- dashboard
      Loader {
        id: dashLoader
        active: scope.dashboard || win.dVis
        sourceComponent: Dashboard {
          x: win.dx
          y: win.dy
          width: win.dw
          height: win.dh
          visible: win.dVis
          opacity: dLiq.active ? dLiq.contentOpacity : (1 - win.dOff) * dMorph.fade * morphSw.gate("dashboard")
          transform: [
            Matrix4x4 { matrix: dashDeform.matrixAt(win.dw / 2, win.dh / 2) },
            Scale { origin.x: win.dw / 2; origin.y: 0; xScale: dLiq.contentScale[0]; yScale: dLiq.contentScale[1] },
            Scale { origin.x: win.dw / 2; origin.y: win.dh / 2; xScale: dMorph.grow; yScale: dMorph.grow },
            Translate { x: morphSw.shiftX("dashboard", win.morphFinal("dashboard")); y: dMorph.rise + morphSw.shiftY("dashboard", win.morphFinal("dashboard")) }
          ]
          host: scope.host
          active: scope.dashboard
          startTab: scope.dashTab
          onActiveTabIdChanged: if (ready) scope.dashTab = activeTabId
          onFaceRequested: { scope.dashboard = false; facePicker.open() }
        }
      }

      // ---- launcher
      Loader {
        id: launchLoader
        active: scope.launcher || win.lVis
        // A Loader is a focus scope: without `focus` on it, nothing inside can
        // hold the keyboard, and a drawer created on open has no earlier focus
        // to fall back on.
        focus: scope.launcher
        sourceComponent: Launcher {
          x: win.lx
          y: win.ly
          width: win.lw
          height: win.lh
          visible: win.lVis
          opacity: lLiq.active ? lLiq.contentOpacity : (1 - win.lOff) * lMorph.fade * morphSw.gate("launcher")
          transform: [
            Matrix4x4 { matrix: launchDeform.matrixAt(win.lw / 2, win.lh / 2) },
            Scale { origin.x: win.lw / 2; origin.y: win.lh; xScale: lLiq.contentScale[0]; yScale: lLiq.contentScale[1] },
            Scale { origin.x: win.lw / 2; origin.y: win.lh / 2; xScale: lMorph.grow; yScale: lMorph.grow },
            Translate { x: morphSw.shiftX("launcher", win.morphFinal("launcher")); y: lMorph.rise + morphSw.shiftY("launcher", win.morphFinal("launcher")) }
          ]
          active: scope.launcher
          screenWidth: win.width
          sideMargin: scope.sidebar || scope.utilities ? (scope.sidebar ? win.sbw : Tk.sizes.utilitiesWidth) : 0
          maxHeight: win.ah - (scope.dashboard ? win.dh : 0) + Tk.padding.extraLarge
          onDismissed: scope.launcher = false
          onOpenSettings: { scope.launcher = false; scope.host.toggleRequested("settings", scope.screen.name, "") }
          onClipRowChanged: if (clipRow) win.cpRow = clipRow
        }
      }

      // ---- clipboard preview (beside the launcher)
      Loader {
        id: cpLoader
        active: win.cpVis
        sourceComponent: ClipboardPreview {
          x: win.cpx + Tk.padding.large
          y: win.cpy + Tk.padding.large
          width: win.cpw - win.cpPadH
          height: win.cph - win.cpPadV
          opacity: cpLiq.active ? cpLiq.contentOpacity : (1 - win.cpOff) * cpMorph.fade
          transform: [
            Matrix4x4 { matrix: cpDeform.matrixAt(win.cpw / 2 - Tk.padding.large, win.cph / 2 - Tk.padding.large) },
            Scale { origin.x: win.cpw / 2 - Tk.padding.large; origin.y: win.cph - Tk.padding.large; xScale: cpLiq.contentScale[0]; yScale: cpLiq.contentScale[1] },
            Scale { origin.x: win.cpw / 2 - Tk.padding.large; origin.y: win.cph / 2 - Tk.padding.large; xScale: cpMorph.grow; yScale: cpMorph.grow },
            Translate { y: cpMorph.rise }
          ]
          row: win.cpRow
          maxW: win.cpMaxW
          maxH: win.cpMaxH
          textW: win.cpTextW
        }
      }

      // ---- session
      // Clipped at the sidebar's edge while the sidebar is out, so the menu
      // slides out from behind it (Caelestia Panels.qml sessionWrapper clip).
      Item {
        x: win.sClipX
        y: 0
        width: win.sClipW
        height: win.height
        clip: win.sbVis
        Loader {
          id: sessLoader
          active: scope.session || win.sVis
          focus: scope.session
          sourceComponent: Session {
            mirror: scope.mirror
            x: win.sx - win.sClipX
            y: win.sy
            visible: win.sVis
            opacity: sLiq.active ? sLiq.contentOpacity : (1 - win.sOff) * sMorph.fade * morphSw.gate("session")
            transform: [
              Matrix4x4 { matrix: sessDeform.matrixAt(win.sw / 2, win.sh / 2) },
              Scale { origin.x: scope.mirror ? 0 : win.sw; origin.y: win.sh / 2; xScale: sLiq.contentScale[0]; yScale: sLiq.contentScale[1] },
              Scale { origin.x: win.sw / 2; origin.y: win.sh / 2; xScale: sMorph.grow; yScale: sMorph.grow },
              Translate { x: morphSw.shiftX("session", win.morphFinal("session")); y: sMorph.rise + morphSw.shiftY("session", win.morphFinal("session")) }
            ]
            active: scope.session
            onDismissed: scope.session = false
          }
        }
      }

      // ---- sidebar
      Loader {
        id: sidebarLoader
        active: scope.sidebar || win.sbVis
        sourceComponent: Sidebar {
          x: win.sbx
          y: win.sby
          width: win.sbw
          height: win.sbh
          visible: win.sbVis
          opacity: sbLiq.active ? sbLiq.contentOpacity : (1 - win.sbOff) * sbMorph.fade * morphSw.gate("sidebar")
          transform: [
            Matrix4x4 { matrix: sbDeform.matrixAt(win.sbw / 2, win.sbRectY + win.sbRectH / 2 - win.sby) },
            Scale { origin.x: win.sbw / 2; origin.y: win.sbh / 2; xScale: sbMorph.grow; yScale: sbMorph.grow },
            Translate { x: morphSw.shiftX("sidebar", win.morphFinal("sidebar")); y: sbMorph.rise + morphSw.shiftY("sidebar", win.morphFinal("sidebar")) }
          ]
          host: screenScope.host
          scope: screenScope
          active: screenScope.sidebar
        }
      }

      // ---- utilities
      Loader {
        id: utilLoader
        active: scope.utilities || scope.sidebar || win.uVis
        sourceComponent: Utilities {
          x: win.ux
          y: win.uy
          width: win.uw
          visible: win.uVis
          opacity: uLiq.active ? uLiq.contentOpacity : (1 - win.uOff) * uMorph.fade * morphSw.gate("utilities")
          transform: [
            Matrix4x4 { matrix: utilDeform.matrixAt(win.uw / 2, win.uh / 2) },
            Scale { origin.x: win.uw / 2; origin.y: win.uh / 2; xScale: uMorph.grow; yScale: uMorph.grow },
            Translate { x: morphSw.shiftX("utilities", win.morphFinal("utilities")); y: uMorph.rise + morphSw.shiftY("utilities", win.morphFinal("utilities")) }
          ]
          hStretch: utilDeform.m00
          host: screenScope.host
          scope: screenScope
          active: screenScope.utilities || screenScope.sidebar
        }
      }

      // ---- OSD
      // Clipped at the edge it comes out of while the session menu or the
      // sidebar is out (Caelestia Panels.qml osdWrapper clip).
      Item {
        x: scope.mirror ? win.osdEdge : 0
        y: 0
        width: scope.mirror ? win.width - win.osdEdge : win.osdEdge
        height: win.height
        clip: win.sbVis || win.sVis
        Loader {
          id: osdLoader
          active: scope.osd || win.osdVis
          sourceComponent: Osd {
            x: win.osdX - (scope.mirror ? win.osdEdge : 0)
            y: win.osdY
            visible: win.osdVis
            opacity: osdLiq.active ? osdLiq.contentOpacity : (1 - win.osdOff) * osdMorph.fade
            transform: [
              Matrix4x4 { matrix: osdDeform.matrixAt(win.osdW / 2, win.osdH / 2) },
              Scale { origin.x: scope.mirror ? 0 : win.osdW; origin.y: win.osdH / 2; xScale: osdLiq.contentScale[0]; yScale: osdLiq.contentScale[1] },
              Scale { origin.x: win.osdW / 2; origin.y: win.osdH / 2; xScale: osdMorph.grow; yScale: osdMorph.grow },
              Translate { y: osdMorph.rise }
            ]
            mirror: scope.mirror
            sessionOpen: scope.session
          }
        }
      }

      // ---- toasts (Caelestia utilities/toasts)
      Toasts {
        id: toastsView
        x: win.tx
        y: win.ty
        width: implicitWidth
        height: implicitHeight
        visible: !scope.hasFullscreen
      }

      // ---- overview
      // Clipped like Settings, to its rect and the panel area: it grows out
      // of its centre or slides out of its frame edge, the grid animates to
      // its own size, and a row that has just appeared stays hidden until
      // the panel holds it.
      Item {
        id: oClip
        x: Math.max(win.ax, win.ox)
        y: Math.max(win.ay, win.oy)
        width: Math.max(0, Math.min(win.ax + win.aw, win.ox + win.ow) - x)
        height: Math.max(0, Math.min(win.ay + win.ah, win.oy + win.oh) - y)
        visible: win.oVis
        clip: true
        Loader {
          id: overviewLoader
          focus: scope.overview
          // Unsized, so the drawer keeps its own size; centred on its rect.
          x: Math.round(win.ox + (win.ow - width) / 2) - oClip.x
          y: Math.round(win.oy + (win.oh - height) / 2) - oClip.y
          active: scope.overview || win.oVis
          sourceComponent: Overview {
            width: implicitWidth
            height: implicitHeight
            opacity: win.oOpacity * oMorph.fade * morphSw.gate("overview")
            transform: [
              Matrix4x4 { matrix: oDeform.matrixAt(width / 2, height / 2) },
              Scale { origin.x: width / 2; origin.y: height / 2; xScale: oMorph.grow; yScale: oMorph.grow },
              Translate { x: morphSw.shiftX("overview", win.morphFinal("overview")); y: oMorph.rise + morphSw.shiftY("overview", win.morphFinal("overview")) }
            ]
            active: scope.overview
            focus: scope.overview
            screen: scope.screen
            onDismissed: scope.overview = false
            onRefocus: win.regrab()
          }
        }
      }

      // ---- settings
      // Clipped to its rect and to the panel area, as Caelestia's ClipWrapper
      // inside Panels: it comes out from behind the bar.
      Item {
        id: nClip
        x: Math.max(win.ax, win.nx)
        y: Math.max(win.ay, win.ny)
        width: Math.max(0, Math.min(win.ax + win.aw, win.nx + win.nw) - x)
        height: Math.max(0, Math.min(win.ay + win.ah, win.ny + win.nh) - y)
        visible: win.nVis
        clip: true
        Loader {
          id: nexusLoader
          focus: scope.settings
          // Use the same dimensions as the frame. Reading the Loader's own
          // size while it installs the drawer can re-enter its x binding.
          x: Math.round(win.nx + (win.nw - win.nfw) / 2) - nClip.x
          y: Math.round(win.ny + (win.nh - win.nfh) / 2) - nClip.y
          active: scope.settings || win.nVis
          sourceComponent: Settings {
            width: implicitWidth
            height: implicitHeight
            opacity: win.nFade * nMorph.fade * morphSw.gate("settings")
            transform: [
              Matrix4x4 { matrix: nDeform.matrixAt(width / 2, height / 2) },
              Scale { origin.x: width / 2; origin.y: height / 2; xScale: nMorph.grow; yScale: nMorph.grow },
              Translate { x: morphSw.shiftX("settings", win.morphFinal("settings")); y: nMorph.rise + morphSw.shiftY("settings", win.morphFinal("settings")) }
            ]
            active: scope.settings
            screenWidth: scope.screen.width
            screenHeight: scope.screen.height
            version: scope.host.version
            onCloseRequested: scope.settings = false
            onPopOutRequested: { scope.settings = false; scope.settingsWindow = true }
            onFileRequested: (title, filters, pick) => scope.requestFile(title, filters, pick, true)
            onFolderRequested: (title, pick) => scope.requestFile(title, [], pick, true, true)
            onPickerRequested: kind => scope.openPicker(kind, true)
            keyHook: e => screenScope.drawerKey(e)
            navCursor: drawerNav
            pageId: scope.nexusPage
            stack: scope.nexusStack
            onPageIdChanged: scope.nexusPage = pageId
            onStackChanged: scope.nexusStack = stack
          }
        }
      }
    }

    // Match Caelestia's top corner drawer. Animate the complete height once,
    // including both insets. Content and shader share the same moving centre.
    // Outside the panel hover area so a swipe never opens another drawer.
    Item {
      id: notifDrawer
      readonly property real pad: Tk.padding.large
      readonly property real edge: scope.notifPad
      readonly property real stackTop: scope.flipV && scope.utilities ? win.uy + win.uh + Tk.spacing.medium : win.ay
      readonly property real stackBottom: Math.min(win.ay + win.ah,
        scope.session ? win.sy : Infinity,
        scope.osd ? win.osdY : Infinity,
        scope.utilities && !scope.flipV ? win.uy - Tk.spacing.medium : Infinity)
      width: Math.max(0, Math.min(Tk.sizes.notifsWidth, win.aw))
      height: frameStack.implicitHeight > 0 ? frameStack.implicitHeight + pad + edge : 0
      x: scope.mirror ? win.ax : win.ax + win.aw - width
      y: stackTop
      visible: !scope.floatingNotifs && scope.showNotifs && height > 0.5
      transform: Matrix4x4 { matrix: notifDeform.matrixAt(notifDrawer.width / 2, notifDrawer.height / 2) }
      Behavior on height { Anim {} }

      Widgets.ClippingRectangle {
        id: notifClip
        x: scope.mirror ? notifDrawer.edge : notifDrawer.pad
        y: notifDrawer.edge
        width: Math.max(0, parent.width - notifDrawer.pad - notifDrawer.edge)
        height: Math.max(0, parent.height - notifDrawer.pad - notifDrawer.edge)
        color: "transparent"
        radius: Tk.rounding.large
        NotifPopups {
          id: frameStack
          anchors.fill: parent
          framed: true
          mirrored: scope.mirror
          suppressed: !scope.showNotifs || scope.sidebar || scope.floatingNotifs
          maxHeight: Math.max(0, notifDrawer.stackBottom - notifDrawer.stackTop - notifDrawer.pad - notifDrawer.edge)
        }
      }
    }
  }
}
