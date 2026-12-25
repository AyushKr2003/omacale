pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "SessionItems.js" as Items
import "PowerDial.js" as Dial

// Full-screen overlay surface for the radial power dial (ported from the
// fork's Menu.qml). Loaded lazily by ScreenScope only while open or closing.
PanelWindow {
  id: root

  required property var screenScope
  required property var barContent
  required property bool opened

  signal finished()

  screen: screenScope.screen
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "omacale-power"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  anchors { top: true; bottom: true; left: true; right: true }

  readonly property var cfg: Config.o.session
  readonly property bool pureBlack: Config.o.appearance.pureBlack && !Colours.light
  readonly property bool effectiveTransparency: Colours.transparent && !GameMode.enabled && !pureBlack

  SleepProbe { id: sleepProbe }
  readonly property string sleepKind: Items.sleepKind(cfg, sleepProbe.canHibernate, sleepProbe.canSuspend)
  readonly property var actions: Dial.buildActions(cfg, sleepKind, Items)

  readonly property string barPos: screenScope.barPos
  readonly property real viewUnit: (width > 0 && height > 0)
    ? Math.max(0.25, Math.min(width / 1920, height / 1200) * Math.min(1, Tk.uiScale))
    : 1
  readonly property real railWidth: barContent && barContent.visible
    ? (barPos === "top" || barPos === "bottom" ? barContent.height : barContent.width)
    : Tk.barWidth

  property int geometryRevision: 0
  readonly property var powerEntry: { void geometryRevision; return barContent ? barContent.entryFor("power") : null }
  readonly property var powerGlyph: powerEntry && powerEntry.glyph ? powerEntry.glyph : null
  readonly property var logoEntry: { void geometryRevision; return barContent ? barContent.entryFor("logo") : null }

  readonly property var powerRect: {
    void geometryRevision
    if (!barContent || !barContent.visible || !powerEntry || !powerEntry.shown || !powerEntry.visible) return null
    if (powerEntry.width <= 0 || powerEntry.height <= 0) return null
    const p = powerEntry.mapToItem(null, 0, 0)
    return { x: p.x, y: p.y, width: powerEntry.width, height: powerEntry.height }
  }
  readonly property var originInfo: Dial.dialOrigin(barPos, width, height, railWidth, viewUnit, powerRect, !!powerRect)
  readonly property point dialOrigin: Qt.point(originInfo.x, originInfo.y)
  readonly property bool powerAnchored: originInfo.anchored

  readonly property rect logoGeometry: {
    void geometryRevision
    if (!barContent || !barContent.visible || !logoEntry || !logoEntry.shown || !logoEntry.visible)
      return Qt.rect(0, 0, 0, 0)
    if (logoEntry.width <= 0 || logoEntry.height <= 0) return Qt.rect(0, 0, 0, 0)
    const p = logoEntry.mapToItem(null, 0, 0)
    return Qt.rect(p.x, p.y, logoEntry.width, logoEntry.height)
  }

  readonly property string mascotPath: (cfg.gifPath || "").trim()
  property int mascotRevision: 0

  property bool prepared: false
  property bool presenting: false
  property bool cursorReady: false
  property bool hasCursor: false
  property point openingPointer: Qt.point(0, 0)
  property int openGeneration: 0
  property int queryGeneration: -1
  property string pendingAction: ""
  property string pendingCommand: ""
  readonly property real reveal: motion.panelReveal

  visible: opened || prepared || motion.active

  function refreshGeometry() {
    geometryRevision++
    if (opened && cursorReady && !prepared)
      Qt.callLater(preparePointer)
  }

  // Never block opening on hyprctl: wait at most 50ms, then open with nothing selected.
  function requestCursor() {
    if (!opened) return
    cursorFallback.restart()
    if (cursorQuery.running) return
    queryGeneration = openGeneration
    cursorQuery.running = true
  }

  function preparePointer() {
    if (!opened || prepared || !cursorReady) return
    if (!view || view.width <= 0 || view.height <= 0) return
    cursorFallback.stop()
    refreshGeometry()
    if (hasCursor) view.initializePointer(openingPointer.x, openingPointer.y)
    else view.reset()
    prepared = true
    presentDelay.restart()
  }

  function dismiss() {
    screenScope.powerDial = false
  }

  function activate(actionId) {
    if (!opened || !prepared || motion.animating || pendingAction !== "") return
    const entry = actions.find(a => a.id === actionId)
    if (!entry || !entry.command) return
    pendingAction = actionId
    pendingCommand = entry.command
    dismiss()
  }

  function handleOpenedChanged() {
    openGeneration++
    prepared = false
    cursorReady = false
    hasCursor = false
    presentDelay.stop()
    cursorFallback.stop()
    if (!opened) {
      presenting = false
      if (!motion.active) Qt.callLater(() => { if (!root.opened && !motion.active) root.finished() })
      return
    }
    executeAfterClose.stop()
    pendingAction = ""
    pendingCommand = ""
    if (mascotPath !== "") mascotRevision++
    Face.check()
    sleepProbe.probe()
    refreshGeometry()
    Qt.callLater(refreshGeometry)
    requestCursor()
  }

  onOpenedChanged: handleOpenedChanged()
  onWidthChanged: Qt.callLater(refreshGeometry)
  onHeightChanged: Qt.callLater(refreshGeometry)
  onBarContentChanged: Qt.callLater(refreshGeometry)
  Component.onCompleted: {
    if (opened) handleOpenedChanged()
  }

  // Hide the underlying bar power glyph while the morphed handle renders over it.
  Binding {
    target: root.powerGlyph
    property: "opacity"
    value: 0
    when: root.visible && root.powerAnchored && root.powerGlyph !== null
    restoreMode: Binding.RestoreBindingOrValue
  }

  // Fade the bar content out while the dial is up; always restored by Binding.
  Binding {
    target: root.barContent
    property: "opacity"
    value: Math.max(0, 1 - root.reveal * 2.6)
    when: root.visible && root.barContent !== null
    restoreMode: Binding.RestoreBindingOrValue
  }

  Timer {
    id: cursorFallback
    interval: 50
    onTriggered: {
      if (root.opened && !root.cursorReady) {
        root.hasCursor = false
        root.cursorReady = true
        root.preparePointer()
      }
    }
  }

  Timer {
    id: presentDelay
    interval: 16
    onTriggered: if (root.opened && root.prepared) root.presenting = true
  }

  Process {
    id: cursorQuery
    command: ["hyprctl", "cursorpos", "-j"]
    stdout: StdioCollector { id: cursorOutput }
    onExited: code => {
      if (!root.opened || root.prepared) return
      if (root.queryGeneration !== root.openGeneration) {
        Qt.callLater(root.requestCursor)
        return
      }
      try {
        const position = JSON.parse(cursorOutput.text)
        if (code !== 0 || !Number.isFinite(position.x) || !Number.isFinite(position.y))
          throw new Error("Invalid cursor position")
        root.openingPointer = Qt.point(position.x - root.screen.x, position.y - root.screen.y)
        root.hasCursor = true
      } catch (e) {
        root.hasCursor = false
      }
      root.cursorReady = true
      root.preparePointer()
    }
  }

  PowerMotion {
    id: motion
    opened: root.presenting
    onClosed: {
      if (root.pendingCommand !== "") executeAfterClose.restart()
      else root.finished()
    }
  }

  PowerView {
    id: view
    anchors.fill: parent
    actions: root.actions
    twelveHourClock: Sys.h12
    idleHeroShape: Config.o.lock.profilePicShape || "clamShell"
    dialStyle: root.cfg.dialTrack || "rim"
    logoIcon: Config.o.bar.logoIcon || "omarchy"

    barPosition: root.barPos
    borderThickness: Tk.islands ? 0 : Tk.border
    borderRounding: Tk.islands ? Tk.rounding.extraLarge : Tk.borderRounding

    mascotPath: root.mascotPath
    mascotSpeed: root.cfg.gifSpeed > 0 ? root.cfg.gifSpeed : 0.7
    mascotRevision: root.mascotRevision

    baseColour: root.pureBlack
      ? "#000000"
      : (root.effectiveTransparency
        ? Qt.alpha(Colours.palette.m3surface, Math.max(0.42, Colours.trBase + 0.04))
        : Colours.palette.m3surface)
    panelColour: root.effectiveTransparency
      ? Qt.alpha(Colours.palette.m3surfaceContainerLow, Math.max(0.50, Colours.trBase + 0.14))
      : Colours.palette.m3surfaceContainerLow
    panelEdgeColour: root.effectiveTransparency
      ? Qt.alpha(Colours.palette.m3surfaceContainerHigh, Math.max(0.58, Colours.trBase + 0.22))
      : Colours.palette.m3surfaceContainerHigh
    optionColour: Colours.m3surfaceContainerHigh

    railWidth: root.railWidth
    dialOrigin: root.dialOrigin
    dialExpansion: motion.expansion
    handleMorph: motion.expansion
    powerAnchored: root.powerAnchored
    normalPowerFont: root.powerGlyph ? root.powerGlyph.font : Qt.font({ family: Tk.icon, pointSize: 16.5 })
    normalPowerColour: root.powerGlyph ? root.powerGlyph.color : Colours.m3error
    reveal: root.reveal
    backdropReveal: motion.backdropReveal
    contentReveal: motion.contentReveal
    clockReveal: motion.clockReveal
    detailsReveal: motion.detailsReveal
    dialReveal: motion.dialReveal
    cornerReveal: motion.cornerReveal
    acceptingInput: root.opened && root.prepared && motion.expansion === 1 && !motion.animating
    trackingPointer: root.opened
    confirmDangerous: root.cfg.dialConfirm !== false
    statusChipsEnabled: root.cfg.dialChips !== false
    recordingActive: RecordService.running
    keepAwakeActive: IdleService.enabled
    onDismissed: root.dismiss()
    onActionRequested: action => root.activate(action)
  }

  // Keep the bar logo visible in the rail while the rest of the bar fades out.
  LogoIcon {
    visible: root.logoGeometry.width > 0 && root.logoGeometry.height > 0 && opacity > 0.001
    opacity: Math.max(0, (motion.panelReveal - 0.15) / 0.85)
    readonly property int slot: Math.round(Tk.body.large * 1.2)
    readonly property int drawSize: Config.o.bar.logoIcon === "crescent" ? Math.round(Tk.body.large * 1.65) : slot
    x: Math.round(root.logoGeometry.x + (root.logoGeometry.width - width) / 2)
    y: Math.round(root.logoGeometry.y + (root.logoGeometry.height - height) / 2)
    width: drawSize
    height: drawSize
    value: Config.o.bar.logoIcon || "omarchy"
    size: drawSize
    colour: Colours.m3tertiary
  }

  Timer {
    id: executeAfterClose
    interval: 16
    onTriggered: {
      const cmd = root.pendingCommand
      root.pendingCommand = ""
      root.pendingAction = ""
      if (cmd !== "") Sys.run(cmd)
      root.finished()
    }
  }
}
