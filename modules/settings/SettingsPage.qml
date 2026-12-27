import QtQuick
import QtQuick.Layouts
import "../.."
import "SettingsModel.js" as Model

// Caelestia PageBase: title (with a back button on sub-pages) above a
// scrolling column of rows capped at 800px and centred, fading at the edges.
ColumnLayout {
  id: root
  property var page
  property var settings
  property bool isSub: false
  readonly property var rows: page ? page.rows : []
  spacing: Tk.spacing.extraLargeIncreased
  // A new page starts at its top; the old position would leave a short
  // sub-page opened from the bottom of a long one scrolled out of view.
  // What a dialog opens over (common/DialogRowButton.qml).
  readonly property alias flick: flick
  onPageChanged: {
    revealed = null
    flick.contentY = -flick.topMargin
    if (settings && (settings.revealSection || settings.revealKeys)) Qt.callLater(reveal)
  }
  // Scrolls the section a search header pointed at (Settings.openAt) to the
  // top, once the new page's rows are laid out; opened from the keyboard, the
  // cursor goes to the first setting there.
  function reveal() {
    const name = settings.revealSection, keys = settings.revealKeys
    settings.revealSection = ""
    settings.revealKeys = false
    // A Layout places its rows on polish, which hasn't run yet.
    col.ensurePolished()
    let sec = null
    for (let i = 0; name && i < rep.count; i++) {
      const it = rep.itemAt(i)
      if (it && it.visible && it.modelData.type === "section" && it.modelData.text === name) { sec = it; break }
    }
    const nav = settings.navCursor
    if (keys && nav) {
      // Walked from the column, not with nav.stops(): the page is still
      // fading in, and stops() leaves out anything under an item at opacity 0.
      const from = sec ? sec.y : -Infinity
      const ts = stopsIn(col, []).filter(t => t.mapToItem(col, 0, 0).y >= from)
      if (ts.length) nav.setCursor(nav.readingOrder(ts)[0])
    }
    // After the cursor, which scrolls its stop into view on its own.
    if (!sec) return
    scrollTo(sec)
    revealed = sec
    settle.restart()
  }
  function scrollTo(it) {
    const end = flick.contentHeight + flick.bottomMargin - flick.height
    flick.contentY = Math.max(-flick.topMargin, Math.min(it.y - flick.topMargin, end))
  }
  // The section revealed last, kept at the top while the page settles: a
  // custom page above it (Taskbar's Bar list) still grows after the rows are
  // laid out, and would push it out of view.
  property Item revealed: null
  Timer { id: settle; interval: 1200; onTriggered: root.revealed = null }
  Connections {
    target: root.revealed
    function onYChanged() { root.scrollTo(root.revealed) }
  }
  // Near the end of a page the section can't reach the top, and the end it
  // stops at moves as the page grows.
  Connections {
    target: root.revealed ? flick : null
    function onContentHeightChanged() { root.scrollTo(root.revealed) }
  }
  function stopsIn(item, out) {
    if (!item.visible || !item.enabled) return out
    if (item.navTarget === true && item.width > 0 && item.height > 0) out.push(item)
    for (let i = 0; i < item.children.length; i++) stopsIn(item.children[i], out)
    return out
  }

  // The cards that join the rows beside them into one rounded group.
  readonly property var joined: ["seeds", "colourTune", "logoPicker", "shapePicker", "launcherUsage", "screenSelect", "liquidPreset", "motionStyle", "asset", "arrange", "dashboardTabs", "quickToggleList", "widgetList"]
  function groupable(r) { return !!r && r.type !== "section" && (r.type !== "custom" || joined.indexOf(r.comp) >= 0) }
  // The nearest row that shows, above (-1) or below (1): one left out of the
  // page leaves its neighbours joined, with the group's corners.
  function beside(i, by) {
    for (let j = i + by; j >= 0 && j < rows.length; j += by) {
      const r = rows[j]
      if (r && shows(r)) return r
    }
    return null
  }
  function isFirst(i) { return !groupable(beside(i, -1)) }
  function isLast(i) { return !groupable(beside(i, 1)) }
  function holds(r) { return Model.whenHolds(r.when, k => Config.get(k)) }
  function shows(r) { return !r.hide || holds(r) }
  // A header with every row under it left out (`hide`) is left out too: in
  // search results, a header names the place of rows that matched but are
  // hidden while their feature is off.
  function headerShows(i) {
    for (let j = i + 1; j < rows.length && rows[j].type !== "section"; j++) if (shows(rows[j])) return true
    return false
  }
  // The first header shown drops its top gap, even with hidden ones above it.
  function firstShown(i) {
    for (let j = 0; j < i; j++) if (rows[j].type !== "section" && shows(rows[j])) return false
    return true
  }
  readonly property var files: ({
    toggle: "rows/RowToggle.qml", stepper: "rows/RowStepper.qml", slider: "rows/RowSlider.qml", select: "rows/RowSelect.qml",
    text: "rows/RowText.qml", nav: "rows/RowNav.qml", section: "../../components/SectionHeader.qml",
    preview: "cards/StylePreview.qml", presets: "cards/PresetPicker.qml", liquidPreview: "cards/LiquidPreview.qml", liquidPreset: "cards/LiquidPreset.qml", motionStyle: "cards/MotionStyle.qml", seeds: "cards/SeedPicker.qml", colourTune: "cards/ColourTune.qml", logoPicker: "cards/LogoPicker.qml", keybinds: "cards/KeybindsCard.qml", lock: "cards/LockCard.qml", notifs: "cards/NotifCard.qml", osd: "cards/OsdCard.qml", looknfeel: "cards/LookNFeelCard.qml", about: "cards/AboutCard.qml",
    network: "pages/NetworkPage.qml", networkDetail: "pages/NetworkDetail.qml",
    bluetooth: "pages/BluetoothPage.qml", btPair: "pages/BtPairing.qml", btDevice: "pages/BtDevice.qml",
    audio: "pages/AudioPage.qml", appVolumes: "pages/AppVolumes.qml",
    wallpapers: "pages/WallpaperGrid.qml", apps: "pages/AppsPage.qml", allApps: "pages/AllApps.qml", appInfo: "pages/AppInfo.qml",
    plugins: "pages/PluginsPage.qml", pluginInfo: "pages/PluginInfo.qml",
    taskbarApps: "pages/TaskbarAppsPage.qml", taskbarAppPicker: "pages/TaskbarAppPicker.qml",
    widgetList: "cards/WidgetList.qml", trayIcons: "pages/TrayIcons.qml", peripheralList: "pages/PeripheralList.qml", barLayout: "pages/LayoutPage.qml",
    sessionButtons: "cards/SessionButtons.qml", asset: "cards/AssetRow.qml", arrange: "rows/RowArrange.qml", resetButton: "rows/ResetAll.qml",
    wallpaperActions: "cards/WallpaperActions.qml", visualiserPreview: "cards/VisualiserPreview.qml", widgetOptions: "cards/WidgetOptions.qml",
    quickToggleList: "cards/QuickToggleList.qml", updates: "pages/UpdatesPage.qml",
    dashboardTabs: "cards/DashboardTabs.qml", shapePicker: "cards/ShapePicker.qml", launcherUsage: "../launcher/UsageClearRow.qml",
    screens: "pages/ScreensCard.qml", screenSelect: "rows/ScreenSelect.qml",
    display: "pages/DisplayPage.qml", displayProfiles: "pages/DisplayProfiles.qml", displayWorkspaces: "pages/DisplayWorkspaces.qml",
    displayBrightnessList: "pages/DisplayBrightnessList.qml", displayNight: "pages/DisplayNight.qml", displayTextSize: "pages/DisplayTextSize.qml"
  })

  RowLayout {
    Layout.fillWidth: true
    spacing: Tk.spacing.largeIncreased
    IconButton {
      visible: root.isSub
      type: "tonal"
      icon: "arrow_back"
      inactiveColour: Colours.m3surfaceContainerHigh
      inactiveOnColour: Colours.m3onSurfaceVariant
      onClicked: root.settings.back()
    }
    MText {
      Layout.fillWidth: true
      text: root.page ? (root.page.title || root.page.label) : ""
      font.pointSize: Tk.title.large
      weight: Font.Medium
      elide: Text.ElideRight
    }
  }

  FadeFlickable {
    id: flick
    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.topMargin: -topMargin
    topMargin: Tk.padding.large
    bottomMargin: Tk.padding.extraLarge
    // A dialog in it (dialogHost) isn't faded with the rows.
    fadeSize: root.settings && root.settings.dialog ? 1 : height * fadeAmount
    contentHeight: col.implicitHeight

    ColumnLayout {
      id: col
      x: Math.round((flick.width - width) / 2)
      width: Math.min(Tk.sizes.nexusMaxContentWidth, flick.width)
      spacing: Tk.spacing.extraSmall / 2

      Repeater {
        id: rep
        model: root.rows
        Loader {
          required property var modelData
          required property int index
          readonly property bool live: root.holds(modelData)
          Layout.fillWidth: true
          // `hide: true` leaves the row out while its `when` doesn't hold.
          visible: (live || !modelData.hide) && (modelData.type !== "section" || root.headerShows(index))
          enabled: live
          opacity: live ? 1 : 0.38
          Behavior on opacity { Anim { type: "effects" } }
          Component.onCompleted: {
            const f = modelData.trail ? "rows/RowCrumb.qml" : root.files[modelData.type === "custom" ? modelData.comp : modelData.type]
            // Only a page's first header drops its top gap (Caelestia pages
            // set `first` on that one alone); a header after a card keeps it.
            if (f) setSource(Qt.resolvedUrl(f), { row: modelData, settings: root.settings, first: modelData.type === "section" ? root.firstShown(index) : root.isFirst(index), last: root.isLast(index) })
          }
          onLoaded: {
            if (modelData.type === "section") item.first = Qt.binding(() => root.firstShown(index))
            else {
              item.first = Qt.binding(() => root.isFirst(index))
              item.last = Qt.binding(() => root.isLast(index))
            }
          }
        }
      }

      // Empty search state
      ColumnLayout {
        visible: root.page && root.page.id === "__search" && root.rows.length === 0
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Tk.spacing.extraLargeIncreased
        spacing: Tk.spacing.small
        MIcon { Layout.alignment: Qt.AlignHCenter; text: "manage_search"; size: Tk.iconSize.extraLarge * 1.3; color: Colours.m3onSurfaceVariant }
        MText { Layout.alignment: Qt.AlignHCenter; text: "No matching settings"; font.pointSize: Tk.body.large; weight: Font.Medium; color: Colours.m3onSurfaceVariant }
        MText { Layout.alignment: Qt.AlignHCenter; text: "Try another word, like “blur” or “clock”"; color: Colours.m3outline }
      }
    }
  }
}
