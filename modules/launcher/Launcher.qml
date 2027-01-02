import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../.."
import "../../services/Calc.js" as Calc
import "../../core/LauncherSearch.js" as LS

// Caelestia launcher: results list above a pill search bar, keyboard driven.
// Typing ">" lists Omarchy actions instead of apps; ">wallpaper " and
// ">theme " swap the list for the wallpaper carousel (Caelestia ContentList).
// Typing ":" walks the Omarchy menu itself, drawn as launcher rows and backed
// by Omarchy's own menu engine (MenuService). ">calc " is Caelestia's
// calculator (items/CalcItem.qml): one row with the answer, Enter copies it.
// ">clipboard " is Omarchy's clipboard history (ClipboardService); the
// selected entry's text or image shows in its own panel beside the launcher
// (ClipboardPreview, placed by ScreenScope, as Caelestia PR #1298).
// ">emoji " is the fork's emoji picker over Omarchy's list (EmojiGrid).
Item {
  id: root

  property bool active: false
  property real maxHeight: Tk.px(800)
  signal dismissed()
  signal openSettings()
  readonly property var cfg: Config.o.launcher
  readonly property string prefix: cfg.actionPrefix || ">"
  readonly property string menuPrefix: cfg.menuPrefix || ":"

  readonly property int padding: Tk.padding.large
  readonly property int itemH: Tk.sizes.launcherItemHeight
  readonly property string wallPrefix: prefix + "wallpaper "
  readonly property string themePrefix: prefix + "theme "
  readonly property string calcPrefix: prefix + "calc "
  readonly property string clipPrefix: prefix + "clipboard "
  readonly property string emojiPrefix: prefix + "emoji "
  readonly property string mode: search.text.startsWith(wallPrefix) ? "wallpapers"
                               : search.text.startsWith(themePrefix) ? "themes"
                               : search.text.startsWith(calcPrefix) ? "calc"
                               : search.text.startsWith(clipPrefix) ? "clipboard"
                               : search.text.startsWith(emojiPrefix) ? "emoji"
                               : search.text.startsWith(menuPrefix) ? "menu" : "apps"
  readonly property bool actionMode: mode === "apps" && search.text.startsWith(prefix)
  readonly property bool menuMode: mode === "menu"
  readonly property bool calcMode: mode === "calc"
  readonly property bool clipMode: mode === "clipboard"
  // One scan per picker opening, including when a closing drawer reopens
  // before the carousel is destroyed. Ordinary app searches need neither list.
  readonly property string pickerMode: active && (mode === "wallpapers" || mode === "themes") ? mode : ""
  onPickerModeChanged: if (pickerMode) Wallpapers.reload(pickerMode)
  // The modes that draw into the results list, as opposed to the carousel.
  readonly property bool listMode: animState === "apps" || animState === "menu" || animState === "calc" || animState === "clipboard"
  readonly property bool clipShown: animState === "clipboard"
  readonly property bool emojiMode: mode === "emoji"
  readonly property bool emojiShown: animState === "emoji"
  // Sizes lag `mode` behind a fade, as Caelestia's animState.
  property string animState: mode
  property real screenWidth: 0
  // The width of an open sidebar/utilities, which the carousel keeps clear of.
  property real sideMargin: 0
  readonly property string query: search.text.split(" ").slice(1).join(" ")
  readonly property string menuQuery: menuMode ? search.text.slice(menuPrefix.length) : ""
  property string pendingText: ""

  // Open straight into a carousel ("wallpaper" / "theme"), the Omarchy menu
  // ("menu"), the clipboard ("clipboard") or the emojis ("emoji"), e.g. from IPC.
  function openMode(kind) {
    const text = kind === "menu" ? menuPrefix : prefix + kind + " "
    if (active) { search.text = text; search.forceActiveFocus() }
    else pendingText = text
  }

  // ---------------------------------------------------------- Omarchy menu
  // Where in the menu tree ":" is looking, and how it got there. Omarchy's
  // Menu.qml keeps the same pair (activeMenu / navStack): the stack is what
  // makes going back retrace the route taken rather than the tree.
  property string menuPath: "root"
  property var menuStack: []

  function menuGo(id, push) {
    if (push && id !== menuPath) menuStack = menuStack.concat([menuPath])
    menuPath = id
    // Drop the query, keep the mode: the prefix alone is the menu's "root".
    search.text = menuPrefix
    list.currentIndex = 0
    settleCursor()
    MenuService.open(id)
  }

  function menuBack() {
    if (menuStack.length > 0) {
      const previous = menuStack[menuStack.length - 1]
      menuStack = menuStack.slice(0, menuStack.length - 1)
      menuGo(previous, false)
    } else if (menuPath !== "root") menuGo(MenuService.parentOf(menuPath), false)
  }

  function menuReset() { menuStack = []; menuPath = "root" }

  // Omarchy's settleCursor(): a disabled row can't take the cursor, so park it
  // on the first row that can (a submenu of software you already have opens
  // with the highlight on the first thing still worth picking).
  function settleCursor() {
    if (!menuMode) return
    for (let i = Math.max(0, list.currentIndex); i < results.length; i++) {
      if (!results[i].disabled) { list.currentIndex = i; return }
    }
  }

  // ------------------------------------------------------------ calculator
  // Caelestia hands the expression to libqalculate; Omacale evaluates it with
  // its own small engine (services/Calc.js), since Omarchy has no calculator.
  // The one row is a constant object, so typing re-evaluates in place rather
  // than recreating the row on every key.
  readonly property var calcRow: ({ calc: true })
  readonly property string calcExpr: calcMode ? search.text.slice(calcPrefix.length) : ""
  readonly property var calcResult: calcExpr.trim() ? Calc.evaluate(calcExpr) : null
  // "Open in calculator" is qalc in the terminal, as in Caelestia, and only
  // offered when qalc is installed.
  property bool hasQalc: false
  Process {
    id: qalcProbe
    command: ["bash", "-c", "command -v qalc"]
    onExited: code => root.hasQalc = code === 0
  }
  function openQalc() {
    Quickshell.execDetached(["omarchy-launch-tui", "qalc", "-i", calcExpr])
    root.dismissed()
  }

  // ------------------------------------------------------------- clipboard
  // Omarchy's clipboard panel keys: Enter pastes into the window the
  // launcher was opened over, Shift+Enter only copies, Alt+Enter opens the
  // entry (a link in the browser, text in the editor, an image in the
  // viewer), Delete removes it and Shift+Delete clears the history.
  property bool clipConfirm: false
  // A delete rebuilds the rows; the cursor stays where it was, as Omarchy's
  // removeDisplayIndex keeps it, instead of going back to the top.
  property int keepIndex: -1
  // ScreenScope slides the preview panel out while this holds.
  readonly property bool previewWanted: active && clipShown && results.length > 0
  readonly property var clipRow: clipMode && list.currentItem && list.currentItem.modelData
    && list.currentItem.modelData.entryType !== undefined ? list.currentItem.modelData : null

  function isClipRow(r) { return !!r && r.entryType !== undefined && r.fullText !== undefined }
  function activateClip(r, mods) {
    if (mods & Qt.AltModifier) ClipboardService.open(r)
    else if (mods & Qt.ShiftModifier) ClipboardService.copy(r)
    else ClipboardService.paste(r)
    root.dismissed()
  }
  function clipDelete() {
    if (clipRow) clipDeleteAt(clipRow, list.currentIndex)
  }
  // A row's own delete button (PR #1298's ClipboardItem): the cursor stays
  // on its row, or moves up one if the row removed was above it.
  function clipDeleteAt(r, at) {
    const cur = list.currentIndex
    keepIndex = Math.max(0, Math.min(at < cur ? cur - 1 : cur, results.length - 2))
    ClipboardService.remove(r.index)
  }
  function clipClear() {
    if (ClipboardService.history.length > 0) clipConfirm = true
  }

  // The clipboard's filter shows only one kind of entry. It is cut before the
  // engine caps its rows, so an old image is not lost behind fifty newer
  // texts; each row's `index` goes back to its place in the whole history,
  // which is what delete, paste and copy look an entry up by.
  property string clipFilter: "all"
  function clipRows() {
    const eng = ClipboardService.engine
    if (!eng) return []
    const f = LS.clipFiltered(ClipboardService.history, clipFilter)
    const rows = eng.displayRows(f.entries, query, ClipboardService.rowLimit)
    for (let i = 0; i < rows.length; i++) rows[i].index = f.map[rows[i].index]
    return rows
  }

  // ---------------------------------------------------------------- emojis
  // Omarchy's picker keys where it has them: Enter inserts into the window the
  // launcher was opened over. Shift+Enter copies, as for the clipboard, and
  // Ctrl+F / Ctrl+T are the heart and the skin tone.
  property string emojiCat: "all"
  function pickEmoji(item, copy) {
    if (!item) return
    if (copy) EmojiService.copy(item)
    else EmojiService.insert(item)
    root.dismissed()
  }
  // True when the key was the grid's.
  function emojiKey(e) {
    const g = emojiLoader.item
    if (!emojiShown || !g) return false
    const ctrl = !!(e.modifiers & Qt.ControlModifier), vim = ctrl && cfg.vimKeybinds
    if (e.key === Qt.Key_Left || (vim && e.key === Qt.Key_H)) g.move(-1, 0)
    else if (e.key === Qt.Key_Right || (vim && e.key === Qt.Key_L)) g.move(1, 0)
    else if (e.key === Qt.Key_Up || (vim && e.key === Qt.Key_K)) g.move(0, -1)
    else if (e.key === Qt.Key_Down || (vim && e.key === Qt.Key_J)) g.move(0, 1)
    else if (e.key === Qt.Key_PageDown) g.page(1)
    else if (e.key === Qt.Key_PageUp) g.page(-1)
    else if (ctrl && e.key === Qt.Key_F) EmojiService.toggleFavourite(g.current)
    else if (ctrl && e.key === Qt.Key_T) EmojiService.cycleTone()
    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) pickEmoji(g.current, !!(e.modifiers & Qt.ShiftModifier))
    else return false
    return true
  }

  // ------------------------------------------------------------------ tabs
  // The clipboard's filters, the emoji categories and the wallpaper carousel's
  // folders share one PillTabs and its keys: Alt+1..9, and Tab / Shift+Tab unless vim keys have
  // Tab. The folder tabs show only with Settings › Launcher › Folder tabs and
  // two or more folders, and open on the current wallpaper's.
  readonly property var clipTabs: [{ id: "all", text: "All" }, { id: "text", text: "Text" }, { id: "images", text: "Images" }, { id: "files", text: "Files" }]
  property string wallTab: ""
  property bool wallTabChosen: false
  readonly property var wallTabList: cfg.wallpaperTabs ? LS.wallFolders(Wallpapers.walls) : []
  readonly property bool wallTabsShown: animState === "wallpapers" && wallTabList.length >= 2
  readonly property string wallFolder: wallTabsShown ? (wallTabList.some(t => t.id === wallTab) ? wallTab : wallTabList[0].id) : ""
  readonly property bool tabsShown: clipShown || emojiShown || wallTabsShown
  readonly property var tabModel: clipShown ? clipTabs : emojiShown ? EmojiService.categories : wallTabList
  readonly property string tabCurrent: clipShown ? clipFilter : emojiShown ? emojiCat : wallFolder
  // The room the tabs take, only while they show.
  readonly property real tabsExtra: tabsShown ? tabs.implicitHeight + Tk.spacing.small : 0

  function syncWallTab() { if (!wallTabChosen) wallTab = LS.currentFolder(Wallpapers.walls, Wallpapers.currentWall) }
  function setTab(tabId) {
    if (clipShown) { clipFilter = tabId; clipConfirm = false }
    else if (emojiShown) emojiCat = tabId
    else if (wallTabsShown) { wallTab = tabId; wallTabChosen = true }
  }
  function cycleTab(delta) {
    const n = tabModel.length
    if (n < 2) return
    let at = 0
    for (let i = 0; i < n; i++) if (tabModel[i].id === tabCurrent) at = i
    setTab(tabModel[(at + delta + n) % n].id)
  }
  // True when the key was one of the tabs'.
  function tabKey(e) {
    if (!tabsShown) return false
    if ((e.modifiers & Qt.AltModifier) && e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
      if (e.key - Qt.Key_1 < tabModel.length) setTab(tabModel[e.key - Qt.Key_1].id)
      return true
    }
    if (cfg.vimKeybinds) return false
    if (e.key === Qt.Key_Backtab || (e.key === Qt.Key_Tab && (e.modifiers & Qt.ShiftModifier))) { cycleTab(-1); return true }
    if (e.key === Qt.Key_Tab) { cycleTab(1); return true }
    return false
  }
  Connections {
    target: Wallpapers
    function onWallsChanged() { if (root.mode === "wallpapers") root.syncWallTab() }
    function onCurrentWallChanged() { if (root.mode === "wallpapers") root.syncWallTab() }
  }

  onModeChanged: {
    if (mode === "calc") qalcProbe.running = true
    if (mode === "emoji") { EmojiService.load(); emojiCat = EmojiService.state.recent.length ? "recent" : "all" }
    if (mode === "menu") { menuReset(); MenuService.open("root") }
    if (mode === "wallpapers") { wallTabChosen = false; syncWallTab() }
    clipConfirm = false
  }

  readonly property var actions: [
    { name: "Calculator", comment: "Do simple maths equations", icon: "calculate", autocomplete: "calc" },
    { name: "Clipboard", comment: "Browse the clipboard history", icon: "content_paste", autocomplete: "clipboard" },
    { name: "Emoji", comment: "Find and insert an emoji", icon: "mood", autocomplete: "emoji" },
    { name: "Settings", comment: "Open Omacale settings", icon: "settings", settings: true },
    { name: "Lock", comment: "Lock the screen", icon: "lock", cmd: "omarchy system lock", dangerous: true },
    { name: "Logout", comment: "End this session", icon: "logout", cmd: "omarchy system logout", dangerous: true },
    { name: "Shutdown", comment: "Power off", icon: "power_settings_new", cmd: "omarchy system shutdown", dangerous: true },
    { name: "Reboot", comment: "Restart the computer", icon: "cached", cmd: "omarchy system reboot", dangerous: true },
    // These autocomplete into the carousel, as Caelestia's Wallpaper/Scheme
    // actions; `cmd` (Omarchy's own pickers) is kept for reference only.
    { name: "Theme", comment: "Change the Omarchy theme", icon: "palette", autocomplete: "theme", cmd: 'theme=$(omarchy-theme-switcher); [[ -n $theme ]] && omarchy-theme-set "$theme"' },
    { name: "Wallpaper", comment: "Change the wallpaper", icon: "wallpaper", autocomplete: "wallpaper", cmd: 'background=$(omarchy-theme-bg-switcher); [[ -n $background ]] && omarchy-theme-bg-set "$background"' },
    { name: "Random", comment: "Next background", icon: "wallpaper", cmd: "omarchy theme bg next" },
    { name: "Nightlight", comment: "Toggle night light", icon: "nightlight", cmd: "omarchy toggle nightlight" },
    // The launcher slides out and is destroyed first (~500ms), or it is in the shot.
    { name: "Screenshot", comment: "Capture a region", icon: "screenshot_region", cmd: "sleep 0.7; omarchy capture screenshot" },
    { name: "Update", comment: "Update the system", icon: "system_update_alt", cmd: "omarchy launch floating-terminal-with-presentation omarchy update" }
  ]

  // The launch counts as they were on opening: the launch that closes the
  // launcher counts too, and must not reshuffle the list on its way out.
  property var usage: null
  function readUsage() { usage = AppUsage.on ? AppUsage.counts : null }
  Connections { target: AppUsage; function onReadyChanged() { root.readUsage() } }

  readonly property var results: {
    if (mode === "wallpapers" || mode === "themes" || emojiMode) return []
    if (menuMode) return MenuService.rows(menuPath, menuQuery)
    if (calcMode) return [calcRow]
    if (clipMode) return clipFilter === "all" ? ClipboardService.rows(query) : clipRows()
    if (actionMode) return LS.filterList(actions.filter(a => cfg.dangerousActions || !a.dangerous), search.text.slice(prefix.length), a => [a.name], cfg.fuzzy)
    return LS.searchApps(AppService.launchable, search.text, { favs: cfg.favouriteApps, usage: usage, fuzzy: cfg.fuzzy, prefix: cfg.fieldPrefix })
  }

  // Row buttons (Caelestia items/AppItem.qml). Hiding takes the row out, and
  // the cursor stays where it was, as after a clipboard delete; a favourite
  // moves in the list, and the cursor follows the app.
  function hideApp(app, at) {
    if (!app) return
    const cur = list.currentIndex
    keepIndex = Math.max(0, Math.min(at < cur ? cur - 1 : cur, results.length - 2))
    AppService.setIn("launcher.hiddenApps", app.id, true)
  }
  function favApp(app) {
    if (!app) return
    AppService.setIn("launcher.favouriteApps", app.id, !AppService.isIn("launcher.favouriteApps", app.id))
    Qt.callLater(() => { const i = results.findIndex(r => r.id === app.id); if (i >= 0) list.currentIndex = i })
  }

  // Results are DesktopEntry objects, entries of `actions`, or menu rows.
  function isApp(r) { return !!r && typeof r.execute === "function" }
  function isMenuRow(r) { return !!r && r.itemId !== undefined }
  function activate(r, mods) {
    if (!r) return
    if (isMenuRow(r)) { activateMenuRow(r); return }
    if (isClipRow(r)) { activateClip(r, mods || 0); return }
    // Caelestia CalcItem: copy the answer (qalc's raw result) and close.
    if (r.calc) {
      if (!calcResult || calcResult.error) return
      Quickshell.execDetached(["wl-copy", calcResult.value])
      root.dismissed()
      return
    }
    if (!isApp(r) && r.settings) { root.openSettings(); return }
    if (!isApp(r) && r.autocomplete) { search.text = prefix + r.autocomplete + " "; return }
    if (isApp(r)) AppService.launch(r); else Sys.run(r.cmd)
    root.dismissed()
  }

  // Omarchy's Menu.qml activateIndex(): a submenu or link is walked into, an
  // app row is launched, anything else runs its action.
  // Omarchy's Appearance › Theme and Appearance › Background (formerly Style › *)
  // run its own image picker; here they open the launcher's carousel instead,
  // unless Settings › Keybinds › Picker says "Omarchy default". The ids are
  // Omarchy's (default/omarchy/omarchy-menu.jsonc); nothing is written to its
  // menu file.
  readonly property var pickerRows: ({
    "appearance.theme": "theme",
    "appearance.background": "wallpaper",
    "style.theme": "theme",
    "style.background": "wallpaper"
  })
  function activateMenuRow(row) {
    if (row.disabled) return
    if (row.kind === "menu" || row.kind === "link") { menuGo(row.target || row.itemId, true); return }
    const picker = pickerRows[row.itemId]
    if (picker && (picker === "theme" ? Config.o.launcher.themePicker : Config.o.launcher.wallpaperPicker) !== "omarchy") {
      openMode(picker)
      return
    }
    if (row.kind === "app") {
      const entry = DesktopEntries.byId(row.appId)
      if (entry) AppService.launch(entry)
    } else MenuService.run(row.action)
    root.dismissed()
  }

  // A disabled row (software already installed) stays listed but the cursor
  // steps over it, as it does in Omarchy's menu.
  function stepList(delta) {
    const l = currentList()
    if (!l) return
    const step = () => delta > 0 ? l.incrementCurrentIndex() : l.decrementCurrentIndex()
    step()
    if (!menuMode) return
    for (let i = 0; i < results.length; i++) {
      const row = results[l.currentIndex]
      if (!row || !row.disabled) return
      step()
    }
  }

  function opened() {
    readUsage()
    menuReset()
    clipConfirm = false
    clipFilter = "all"
    wallTabChosen = false
    search.text = pendingText
    pendingText = ""
    list.currentIndex = 0
    Qt.callLater(() => search.forceActiveFocus())
  }
  onActiveChanged: {
    if (active) opened()
    else Wallpapers.stopPreview()
    disarmPointer()
  }
  Component.onDestruction: Wallpapers.stopPreview()

  // One cursor for mouse and keys, as Omarchy's launcher/clipboard: hovering a
  // row moves currentIndex there, and the keys carry on from it. Only real
  // pointer motion counts (Omarchy's Ui/PointerMoveGate), so rows sliding
  // under a still pointer on keyboard scroll or a new search don't steal it.
  property bool pointerPrimed: false
  property point pointerLast
  function disarmPointer() { pointerPrimed = false }
  function pointerMoved(area, e) {
    const p = area.mapToItem(null, e.x, e.y)
    const moved = pointerPrimed && (Math.abs(p.x - pointerLast.x) > 1 || Math.abs(p.y - pointerLast.y) > 1)
    if (!pointerPrimed || moved) pointerLast = p
    pointerPrimed = true
    return moved
  }
  function hoverRow(index, area, e) {
    if (pointerMoved(area, e) && !(results[index] && results[index].disabled)) list.currentIndex = index
  }

  readonly property var carouselView: carousel.item
  function currentList() { return listMode ? list : carouselView }

  readonly property int fitRows: Math.floor((maxHeight - searchBox.height - padding * 3 + Tk.spacing.small - (clipShown ? tabsExtra : 0)) / (itemH + Tk.spacing.small))
  // The clipboard keeps its full height while the history is short, so the
  // preview panel beside it (as tall as the launcher) has room for a long
  // text or a tall image.
  readonly property int shownRows: Math.max(0, Math.min(cfg.maxShown, clipShown ? cfg.maxShown : results.length, fitRows))
  readonly property real listH: results.length ? (itemH + Tk.spacing.small) * shownRows - Tk.spacing.small : emptyState.implicitHeight

  // As tall as a full list, so moving between categories doesn't resize it.
  readonly property real emojiH: Math.min(Tk.px(430), maxHeight - searchBox.height - padding * 3 - tabsExtra)
  readonly property real contentW: listMode || emojiShown ? Tk.sizes.launcherItemWidth
    : Math.max(Tk.sizes.launcherItemWidth * 1.2, carouselView ? carouselView.implicitWidth : 0)
  // The tabs add their own height, and only while they show.
  readonly property real contentH: emojiShown ? emojiH + tabsExtra : listMode ? listH + (clipShown ? tabsExtra : 0) : Tk.sizes.launcherWallpaperHeight + (wallTabsShown ? tabsExtra : 0)

  implicitWidth: contentW + padding * 2
  implicitHeight: contentH + padding + padding + searchBox.height + Math.max(0, padding - Tk.frameBorder)
  Behavior on implicitWidth { enabled: root.active; Anim {} }
  Behavior on implicitHeight { enabled: root.active; Anim {} }

  Behavior on animState {
    SequentialAnimation {
      Anim { target: body; property: "opacity"; from: 1; to: 0; type: "effects" }
      PropertyAction {}
      Anim { target: body; property: "opacity"; from: 0; to: 1; type: "effects" }
    }
  }

  Item {
    id: body
    x: root.padding
    y: root.padding
    width: root.contentW
    height: root.contentH
    clip: true

    // Caelestia launcher/AppList.qml, with the edge fade of Omarchy's menu
    // (as Settings' pages have) while it can scroll.
    FadeListView {
      id: list
      visible: root.listMode
      y: root.clipShown ? root.tabsExtra : 0
      width: Tk.sizes.launcherItemWidth
      height: root.listH
      clip: true
      fadeSize: Tk.px(28)
      model: ScriptModel {
        values: root.results
        onValuesChanged: {
          list.currentIndex = root.keepIndex >= 0 ? root.keepIndex : 0
          root.keepIndex = -1
          root.settleCursor()
          root.disarmPointer()
        }
      }
      spacing: Tk.spacing.small
      currentIndex: 0
      ScrollBar.vertical: MScrollBar { flickable: list }
      add: Transition { Anim { type: "effects"; property: "opacity"; from: 0; to: 1 } }
      remove: Transition { Anim { type: "effects"; property: "opacity"; from: 1; to: 0 } }
      move: Transition {
        Anim { property: "y" }
        Anim { type: "effects"; property: "opacity"; to: 1 }
      }
      addDisplaced: Transition {
        Anim { property: "y"; type: "standardSmall" }
        Anim { type: "effects"; property: "opacity"; to: 1 }
      }
      displaced: Transition {
        Anim { property: "y" }
        Anim { type: "effects"; property: "opacity"; to: 1 }
      }
      highlightFollowsCurrentItem: false
      // Omarchy's menu `revealCursor`: the selected row stops short of the
      // edge, clear of the fade, with the next row peeking past it; the
      // first and last rows still reach the edges, where there is no fade.
      preferredHighlightBegin: fadeSize
      preferredHighlightEnd: height - fadeSize
      highlightRangeMode: ListView.ApplyRange
      highlight: Rectangle {
        radius: Tk.rounding.large
        color: Colours.m3onSurface
        opacity: 0.08
        y: list.currentItem ? list.currentItem.y : 0
        width: list.width
        height: list.currentItem ? list.currentItem.height : 0
        Behavior on y { Anim {} }
      }

      delegate: Item {
        id: item
        required property var modelData
        required property int index
        readonly property var app: root.isApp(modelData) ? modelData : null
        readonly property var menuRow: root.isMenuRow(modelData) ? modelData : null
        readonly property bool isCalc: !!modelData && modelData.calc === true
        readonly property bool isClip: root.isClipRow(modelData)
        readonly property bool buttons: !!app && root.cfg.rowButtons
        readonly property bool isFav: !!app && Config.o.launcher.favouriteApps.indexOf(app.id) >= 0
        readonly property var action: app || menuRow || isCalc || isClip ? null : modelData
        width: list.width
        height: root.itemH

        Item {
          anchors.fill: parent
          property real radius: Tk.rounding.large
          // The list highlight is the hover veil, so there is one highlight.
          StateLayer {
            id: rowLayer
            showHoverBackground: false
            onPositionChanged: e => root.hoverRow(item.index, rowLayer, e)
            onClicked: root.activate(item.modelData)
          }
        }
        // Caelestia launcher/items/CalcItem.qml
        RowLayout {
          visible: item.isCalc
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.margins: Tk.padding.medium
          spacing: Tk.spacing.medium

          readonly property var res: root.calcResult

          MIcon {
            Layout.alignment: Qt.AlignVCenter
            text: "function"
            size: Tk.iconSize.extraLarge
          }
          MText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            text: !parent.res ? "Type an expression to calculate"
              : parent.res.error ? "error: " + parent.res.error
              : parent.res.parsed + " = " + parent.res.value
            color: !parent.res ? Colours.m3onSurfaceVariant : parent.res.error ? Colours.m3error : Colours.m3onSurface
            elide: Text.ElideLeft
          }
          Rectangle {
            id: qalcPill
            visible: root.hasQalc
            Layout.alignment: Qt.AlignVCenter
            color: Colours.m3tertiary
            radius: Tk.rounding.large
            clip: true
            implicitWidth: (qalcLayer.containsMouse ? qalcLabel.implicitWidth + qalcLabel.anchors.rightMargin : 0) + qalcIcon.implicitWidth + Tk.padding.medium * 2
            implicitHeight: Math.max(qalcLabel.implicitHeight, qalcIcon.implicitHeight) + Tk.padding.small
            Behavior on implicitWidth { Anim { type: "emphasized" } }
            StateLayer {
              id: qalcLayer
              color: Colours.m3onTertiary
              onClicked: root.openQalc()
            }
            MText {
              id: qalcLabel
              anchors.verticalCenter: parent.verticalCenter
              anchors.right: qalcIcon.left
              anchors.rightMargin: Tk.spacing.small
              text: "Open in calculator"
              color: Colours.m3onTertiary
              font.pointSize: Tk.label.medium
              weight: Font.Medium
              opacity: qalcLayer.containsMouse ? 1 : 0
              Behavior on opacity { Anim { type: "effects" } }
            }
            MIcon {
              id: qalcIcon
              anchors.verticalCenter: parent.verticalCenter
              anchors.right: parent.right
              anchors.rightMargin: Tk.padding.medium
              text: "open_in_new"
              color: Colours.m3onTertiary
              size: Tk.iconSize.large
            }
          }
        }
        ClipboardItem {
          visible: item.isClip
          row: item.isClip ? item.modelData : null
          current: list.currentIndex === item.index
          onDeleteRequested: root.clipDeleteAt(item.modelData, item.index)
          anchors.fill: parent
          anchors.leftMargin: Tk.padding.medium
          anchors.rightMargin: Tk.padding.medium
          anchors.topMargin: Tk.padding.small
          anchors.bottomMargin: Tk.padding.small
        }
        Item {
          visible: !item.isCalc && !item.isClip
          anchors.fill: parent
          anchors.leftMargin: Tk.padding.medium
          anchors.rightMargin: Tk.padding.medium
          anchors.topMargin: Tk.padding.small
          anchors.bottomMargin: Tk.padding.small
          // A row whose `disabled:` evaluated true (software already on the
          // machine) reads as listed-but-spent, as it does in Omarchy's menu.
          opacity: item.menuRow && item.menuRow.disabled ? 0.45 : 1

          readonly property string appIcon: item.app ? item.app.icon
            : item.menuRow && item.menuRow.kind === "app" ? item.menuRow.appIcon : ""

          IconImage {
            id: icon
            visible: parent.appIcon !== ""
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: parent.height * 0.8
            asynchronous: true
            source: parent.appIcon ? IconFiles.source(parent.appIcon, "image-missing") : ""
          }
          // Caelestia items/ActionItem.qml: the glyph at the row's start,
          // its own width, the text spacing.medium after it.
          MIcon {
            id: actionIcon
            visible: item.action !== null
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: item.action ? item.action.icon : ""
            size: Tk.iconSize.large * 1.3
            color: Colours.m3onSurfaceVariant
          }
          // Menu glyphs are Nerd Font (or whatever `iconFont:` names, e.g.
          // Omarchy's own "omarchy" family), not Material Symbols.
          MText {
            visible: !!item.menuRow && item.menuRow.icon !== "" && !icon.visible
            anchors.centerIn: icon
            text: item.menuRow ? item.menuRow.icon : ""
            font.family: item.menuRow && item.menuRow.iconFont ? item.menuRow.iconFont : Tk.mono
            font.pointSize: Tk.body.large
            color: Colours.m3onSurfaceVariant
          }
          // A submenu says so, as Omarchy's menu does with its own chevron.
          MIcon {
            id: chevron
            visible: !!item.menuRow && (item.menuRow.kind === "menu" || item.menuRow.kind === "link")
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "chevron_right"
            size: Tk.iconSize.medium
            color: Colours.m3outline
          }
          // Caelestia items/AppItem.qml: a heart for favourites.
          MIcon {
            id: favIcon
            visible: item.isFav && !item.buttons
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "favorite"
            fill: 1
            color: Colours.m3primary
          }
          // Caelestia AppItem's heart and eye (Settings › Launcher › Row
          // buttons). Above the row's own click, so they never launch.
          Row {
            id: rowButtons
            visible: item.buttons
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Tk.spacing.extraSmall
            IconButton {
              type: "text"
              icon: "favorite"
              padding: Tk.padding.small
              iconFill: item.isFav ? 1 : 0
              inactiveOnColour: item.isFav ? Colours.m3primary : Colours.m3onSurfaceVariant
              onClicked: root.favApp(item.app)
            }
            IconButton {
              type: "text"
              icon: "visibility"
              padding: Tk.padding.small
              iconFill: 0
              onClicked: root.hideApp(item.app, item.index)
            }
          }
          Column {
            anchors.left: item.action ? actionIcon.right : icon.right
            anchors.leftMargin: Tk.spacing.medium
            anchors.right: rowButtons.visible ? rowButtons.left : favIcon.visible ? favIcon.left : chevron.visible ? chevron.left : parent.right
            anchors.rightMargin: rowButtons.visible ? Tk.spacing.small : 0
            anchors.verticalCenter: icon.verticalCenter
            MText {
              width: parent.width
              text: item.app ? item.app.name : item.menuRow ? item.menuRow.label : item.action ? item.action.name : ""
              font.pointSize: Tk.body.medium
              elide: Text.ElideRight
            }
            MText {
              width: parent.width
              text: item.app ? (item.app.comment || item.app.genericName || item.app.name)
                : item.menuRow ? item.menuRow.detail : item.action ? item.action.comment : ""
              color: Colours.m3outline
              elide: Text.ElideRight
              visible: text !== ""
            }
          }
        }
      }
    }

    Loader {
      id: carousel
      active: !root.listMode && !root.emojiShown
      asynchronous: true
      anchors.top: parent.top
      height: Tk.sizes.launcherWallpaperHeight
      anchors.horizontalCenter: parent.horizontalCenter
      sourceComponent: WallpaperList {
        kind: root.animState
        search: root.query
        folder: root.wallFolder
        fuzzy: root.cfg.fuzzy
        screenWidth: root.screenWidth
        sideMargin: root.sideMargin
        onPicked: root.dismissed()
      }
    }

    Loader {
      id: emojiLoader
      active: root.emojiShown
      y: root.tabsExtra
      width: Tk.sizes.launcherItemWidth
      height: root.emojiH
      sourceComponent: EmojiGrid {
        category: root.emojiCat
        query: root.emojiMode ? root.query : ""
        onPicked: (item, copy) => root.pickEmoji(item, copy)
        onHovered: (index, area, e) => { if (root.pointerMoved(area, e)) currentIndex = index }
      }
    }

    // The clipboard's filters and the emoji categories sit above, the wallpaper folders under
    // the carousel; the launcher is as much taller as they are, and only then.
    PillTabs {
      id: tabs
      visible: root.tabsShown
      width: Math.min(parent.width - (root.emojiShown ? Tk.padding.medium * 2 : 0), implicitWidth)
      x: root.clipShown || root.emojiShown ? Tk.padding.medium : (parent.width - width) / 2
      y: root.clipShown || root.emojiShown ? 0 : Tk.sizes.launcherWallpaperHeight + Tk.spacing.small
      model: root.tabModel
      current: root.tabCurrent
      onPicked: tabId => root.setTab(tabId)
    }

    Row {
      id: emptyState
      readonly property bool carouselMode: !root.listMode && !root.emojiShown
      readonly property bool emojiEmpty: root.emojiShown && !!emojiLoader.item && emojiLoader.item.count === 0 && (EmojiService.failed || EmojiService.items.length > 0)
      readonly property bool empty: root.emojiShown ? emojiEmpty : carouselMode ? !!root.carouselView && root.carouselView.count === 0 : root.results.length === 0
      anchors.horizontalCenter: parent.horizontalCenter
      y: (root.clipShown ? root.tabsExtra : 0) + (parent.height - root.tabsExtra - implicitHeight) / 2
      opacity: empty ? 1 : 0
      scale: empty ? 1 : 0.5
      padding: Tk.padding.large
      spacing: Tk.spacing.medium
      Behavior on opacity { Anim { type: "effects" } }
      Behavior on scale { Anim {} }
      readonly property bool clipEmpty: root.clipShown && ClipboardService.history.length === 0
      // A filter with nothing of its kind in a history that has entries.
      readonly property bool kindEmpty: root.clipShown && !clipEmpty && root.clipFilter !== "all" && !root.query.trim()
      MIcon { anchors.verticalCenter: parent.verticalCenter; text: emptyState.carouselMode ? "wallpaper_slideshow" : root.menuMode && !MenuService.available ? "error" : emptyState.clipEmpty ? "content_paste_off" : "manage_search"; size: Tk.iconSize.extraLarge; color: Colours.m3onSurfaceVariant }
      Column {
        anchors.verticalCenter: parent.verticalCenter
        MText {
          text: root.animState === "wallpapers" ? "No wallpapers found" : root.animState === "themes" ? "No themes found"
            : root.menuMode && !MenuService.available ? "Omarchy menu unavailable"
            : root.menuMode && !MenuService.ready ? "Reading the Omarchy menu…"
            : root.clipShown && !ClipboardService.available ? "Omarchy clipboard unavailable"
            : root.emojiShown && EmojiService.failed ? "Omarchy's emoji list unavailable"
            : root.emojiShown && !root.query.trim() ? (root.emojiCat === "favourites" ? "No favourites yet" : "No recent emojis yet")
            : emptyState.clipEmpty ? "Clipboard history is empty"
            : emptyState.kindEmpty ? "No " + (root.clipFilter === "text" ? "text" : root.clipFilter) + " in the history" : "No results"
          color: Colours.m3onSurfaceVariant; font.pointSize: Tk.body.large; weight: Font.Medium
        }
        MText {
          text: root.animState === "wallpapers" && Wallpapers.walls.length === 0
            ? "Try putting some wallpapers in ~/.config/omarchy/backgrounds/" + Wallpapers.currentTheme
            : root.menuMode && !MenuService.available ? "Omarchy's menu engine was not found in " + MenuService.omarchyPath
            : root.clipShown && !ClipboardService.available ? "Omarchy's clipboard engine was not found in " + ClipboardService.omarchyPath
            : root.emojiShown && EmojiService.failed ? "It was not found in " + EmojiService.omarchyPath
            : root.emojiShown && !root.query.trim() ? (root.emojiCat === "favourites" ? "Ctrl+F or the heart adds one" : "The ones you pick show up here")
            : emptyState.clipEmpty && !ClipboardService.recording ? "Enable the omarchy.clipboard plugin to record history"
            : emptyState.clipEmpty ? "Copy something and it shows up here"
            : emptyState.kindEmpty ? "Pick another filter, or copy one"
            : "Try searching for something else"
          color: Colours.m3onSurfaceVariant; font.pointSize: Tk.body.medium
        }
      }
    }
  }

  // Clear-all confirm over the clipboard, as Utilities' recording delete
  // dialog (Caelestia utilities/RecordingDeleteModal.qml). Enter confirms and
  // Escape cancels, from the search field.
  Loader {
    anchors.fill: body
    z: 2
    opacity: root.clipConfirm ? 1 : 0
    active: opacity > 0
    Behavior on opacity { Anim { type: "effects" } }

    sourceComponent: MouseArea {
      hoverEnabled: true
      onClicked: root.clipConfirm = false

      Rectangle {
        anchors.fill: parent
        radius: Tk.rounding.large
        color: Colours.m3scrim
        opacity: 0.5
      }

      Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - Tk.padding.extraLarge, implicitWidth)
        implicitWidth: dialog.implicitWidth + Tk.padding.extraLarge * 2
        implicitHeight: dialog.implicitHeight + Tk.padding.extraLarge * 2
        radius: Tk.rounding.extraLarge
        color: Colours.palette.m3surfaceContainerHigh

        scale: 0
        Component.onCompleted: scale = Qt.binding(() => root.clipConfirm ? 1 : 0)
        Behavior on scale { Anim {} }

        MouseArea { anchors.fill: parent }

        Elevation {
          anchors.fill: parent
          radius: parent.radius
          z: -1
          level: 3
        }

        ColumnLayout {
          id: dialog
          anchors.fill: parent
          anchors.margins: Tk.padding.large * 1.5
          spacing: Tk.spacing.medium

          MText {
            text: "Clear clipboard history?"
            font.pointSize: Tk.body.large
          }
          MText {
            Layout.fillWidth: true
            text: "All " + ClipboardService.history.length + " entries will be removed."
            color: Colours.m3onSurfaceVariant
            font.pointSize: Tk.body.small
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
          }
          RowLayout {
            Layout.topMargin: Tk.spacing.medium
            Layout.alignment: Qt.AlignRight
            spacing: Tk.spacing.medium

            IconTextButton {
              type: "text"
              text: "Cancel"
              fontSize: Tk.body.small
              onClicked: { root.clipConfirm = false; search.forceActiveFocus() }
            }
            IconTextButton {
              type: "text"
              text: "Clear"
              fontSize: Tk.body.small
              onClicked: { ClipboardService.clear(); root.clipConfirm = false; search.forceActiveFocus() }
            }
          }
        }
      }
    }
  }

  // Search bar
  Rectangle {
    id: searchBox
    x: root.padding
    width: parent.width - root.padding * 2
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Math.max(0, root.padding - Tk.frameBorder)
    readonly property int vpad: Math.round((Tk.padding.medium + Tk.padding.large) / 2)
    height: search.implicitHeight + vpad * 2
    radius: height / 2
    color: Colours.m3surfaceContainer

    MIcon {
      id: searchIcon
      anchors.left: parent.left
      anchors.leftMargin: Tk.padding.large
      anchors.verticalCenter: parent.verticalCenter
      text: "search"
      size: Tk.iconSize.medium * 0.9
      color: Colours.m3onSurfaceVariant
    }
    // Where ":" is in the menu tree. Omarchy's menu puts the submenu's title
    // in its header; the launcher has no header, so the route rides in the
    // search bar, in front of what is being typed. Clicking it steps back out.
    Rectangle {
      id: crumb
      readonly property bool shown: root.menuMode && root.menuPath !== "root"
      visible: shown
      anchors.left: searchIcon.right
      anchors.leftMargin: Tk.spacing.medium
      anchors.verticalCenter: parent.verticalCenter
      implicitWidth: crumbText.implicitWidth + Tk.padding.medium * 2
      implicitHeight: crumbText.implicitHeight + Tk.padding.extraSmall * 2
      radius: Tk.rounding.full
      color: Colours.m3secondaryContainer
      MText {
        id: crumbText
        anchors.centerIn: parent
        text: MenuService.pathLabel(root.menuPath)
        color: Colours.m3onSecondaryContainer
        font.pointSize: Tk.label.large
        weight: Font.Medium
      }
      StateLayer {
        radius: Tk.rounding.full
        color: Colours.m3onSecondaryContainer
        onClicked: root.menuBack()
      }
    }
    MTextField {
      id: search
      anchors.left: crumb.shown ? crumb.right : searchIcon.right
      anchors.leftMargin: Tk.spacing.medium
      anchors.right: clearBtn.left
      anchors.rightMargin: Tk.spacing.medium
      anchors.verticalCenter: parent.verticalCenter
      // TextFieldBase's body.small, and the placeholder reuses it.
      font.pointSize: Tk.body.small
      clip: true
      onTextChanged: list.currentIndex = 0
      Keys.onPressed: function(e) {
        root.disarmPointer()
        if (root.clipConfirm) {
          if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) ClipboardService.clear()
          if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Escape) root.clipConfirm = false
          e.accepted = true
          return
        }
        if (e.key === Qt.Key_Escape) { root.dismissed(); e.accepted = true }
        else if (root.tabKey(e)) e.accepted = true
        else if (root.emojiKey(e)) e.accepted = true
        else if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))
                 || (root.cfg.vimKeybinds && (e.modifiers & Qt.ControlModifier) && (e.key === Qt.Key_J || e.key === Qt.Key_N))) { root.stepList(1); e.accepted = true }
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (e.key === Qt.Key_Tab && (e.modifiers & Qt.ShiftModifier))
                 || (root.cfg.vimKeybinds && (e.modifiers & Qt.ControlModifier) && (e.key === Qt.Key_K || e.key === Qt.Key_P))) { root.stepList(-1); e.accepted = true }
        // Omarchy's menu keys: Backspace and Left climb back out of a submenu
        // once the query is empty, Right walks into the row under the cursor.
        // At the top of the menu Backspace is left alone, so it eats the ":"
        // and drops back to the apps list.
        else if (root.menuMode && !root.menuQuery && root.menuPath !== "root"
                 && (e.key === Qt.Key_Backspace || e.key === Qt.Key_Left)) { root.menuBack(); e.accepted = true }
        else if (root.menuMode && e.key === Qt.Key_Right && search.cursorPosition === search.text.length) {
          root.activate(list.currentItem ? list.currentItem.modelData : null)
          e.accepted = true
        }
        // Delete removes the entry once there is nothing after the cursor
        // left to delete, so it still edits the query in the middle of it.
        else if (root.clipMode && e.key === Qt.Key_Delete && (e.modifiers & Qt.ShiftModifier)) { root.clipClear(); e.accepted = true }
        else if (root.clipMode && e.key === Qt.Key_Delete && search.cursorPosition === search.text.length) { root.clipDelete(); e.accepted = true }
        // The fork's Ctrl+D, which Qt's text field would take for a forward delete.
        else if (root.clipMode && (e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_D) { root.clipDelete(); e.accepted = true }
        else if (root.clipMode && (e.key === Qt.Key_PageDown || e.key === Qt.Key_PageUp)) {
          list.currentIndex = Math.max(0, Math.min(root.results.length - 1, list.currentIndex + (e.key === Qt.Key_PageDown ? 6 : -6)))
          e.accepted = true
        }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
          if (root.listMode) root.activate(list.currentItem ? list.currentItem.modelData : null, e.modifiers)
          else if (root.carouselView && root.carouselView.currentItem) root.carouselView.activate(root.carouselView.currentItem.modelData)
          e.accepted = true
        }
      }
      MText {
        anchors.verticalCenter: parent.verticalCenter
        text: 'Type "' + root.prefix + '" for commands, "' + root.menuPrefix + '" for the Omarchy menu'
        color: Colours.m3onSurfaceVariant
        font.pointSize: Tk.body.small
        opacity: search.text ? 0 : 1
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
      opacity: search.text ? 1 : 0
      enabled: search.text !== ""
      Behavior on opacity { Anim { type: "effects" } }
      onClicked: { search.text = ""; search.forceActiveFocus() }
    }
  }
}
