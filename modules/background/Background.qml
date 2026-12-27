import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../.."
import "../../core/ClockModel.js" as CM
import "../../core/LyricsModel.js" as LM
import "../../core/VisualiserModel.js" as VM

// Caelestia modules/background/Background.qml, minus the wallpaper (Omarchy's
// background plugin draws that): the desktop clock, the
// widgets and the audio visualiser, drawn on Hyprland's `bottom` layer, above the wallpaper and below windows.
//
// Caelestia puts both in one full-screen window, which costs a few full-screen
// buffers for its whole life. Here each is a window of its own, sized to what
// it draws: the clock is a card, and the visualiser is as much of the screen
// as its style reaches while it shows and a 1px strip while it is auto-hidden. With both off
// (the default, as in Caelestia) nothing is created at all.
//
// Surfaces on one layer stack in the order they were created, and the clock
// belongs over the bars (Caelestia's behindClock). So the visualiser's surface
// is parked rather than destroyed when it hides, the clock is only created
// once the visualiser's window exists, and a visualiser switched on later has
// the clock re-created above it.
Scope {
  id: root

  required property var screen
  // The bar's exclusive zone, which the visualiser starts beside, and the edge
  // it is on.
  property real barZone: 0
  property string barPos: "left"
  signal drawerRequested(string name, string arg)
  readonly property var cfg: Config.o.background
  // Looked up again whenever Hyprland's monitors change. Quickshell deletes a
  // removed monitor's object and makes a new one when it comes back (a
  // DisplayPort screen dropping on wake), and monitorFor() notifies nothing,
  // so bound to it alone this stayed null until the shell restarted.
  readonly property var monitor: { Hyprland.monitors.values; return Hyprland.monitorFor(screen) }

  // What each screen edge reserves: the frame's border, or the bar's zone.
  // Floating, an edge without the bar reserves nothing.
  readonly property real otherZone: Tk.islands ? 0 : Tk.border
  readonly property real zoneLeft: barPos === "left" ? barZone : otherZone
  readonly property real zoneRight: barPos === "right" ? barZone : otherZone
  readonly property real zoneTop: barPos === "top" ? barZone : otherZone
  readonly property real zoneBottom: barPos === "bottom" ? barZone : otherZone
  readonly property var area: {
    const g = Tk.spacing.medium
    return { left: Math.round(zoneLeft + g), top: Math.round(zoneTop + g), right: Math.round(screen.width - zoneRight - g), bottom: Math.round(screen.height - zoneBottom - g) }
  }

  // ------------------------------------------------------------ clock
  // Room around the card for the drop shadow to spread into.
  readonly property int shadowPad: Tk.padding.extraLargeIncreased
  // Caelestia's clockLoader margins, measured from the screen edges.
  readonly property int clockMargin: Tk.padding.extraLargeIncreased
  // The bar's own breadth (its gap off the edge included), kept clear on its
  // edge whether or not it is shown: the zone less one side's padding.
  readonly property int barExtra: Tk.barZone - (Tk.islands ? Tk.islandPad : Math.max(Tk.padding.small, Tk.border))
  readonly property bool widgetsLayerWanted: DeskWidgets.on || ((root.cfg.desktopClock.enabled || root.cfg.desktopLyrics.enabled) && DeskWidgets.editing)

  property bool restacking: false
  function restackClock() {
    if (!clockLoader.item && !widgetLoader.item && !lyricsLoader.item) return
    restacking = true
    Qt.callLater(() => restacking = false)
  }

  LazyLoader {
    id: clockLoader
    active: root.cfg.desktopClock.enabled && !root.restacking && (!root.cfg.visualiser.enabled || visLoader.item !== null)

    PanelWindow {
      id: clockWin

      readonly property var clockPos: CM.clockPos(
        root.cfg.desktopClock.x,
        root.cfg.desktopClock.y,
        root.cfg.desktopClock.position,
        root.screen.width,
        root.screen.height,
        Math.ceil(clockItem.implicitWidth),
        Math.ceil(clockItem.implicitHeight),
        root.clockMargin,
        root.barPos,
        root.barExtra,
        root.area
      )

      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-clock"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {
        x: DeskWidgets.editing ? 0 : root.shadowPad
        y: DeskWidgets.editing ? 0 : root.shadowPad
        width: DeskWidgets.editing ? 0 : Math.ceil(clockItem.implicitWidth)
        height: DeskWidgets.editing ? 0 : Math.ceil(clockItem.implicitHeight)
      }

      anchors { top: true; left: true }
      margins {
        top: clockWin.clockPos.y - root.shadowPad
        left: clockWin.clockPos.x - root.shadowPad
      }

      implicitWidth: Math.ceil(clockItem.implicitWidth) + root.shadowPad * 2
      implicitHeight: Math.ceil(clockItem.implicitHeight) + root.shadowPad * 2

      DesktopClock {
        id: clockItem
        anchors.fill: parent
        anchors.margins: root.shadowPad
        visible: !DeskWidgets.editing
        covered: !root.allFloating
      }

      MouseArea {
        anchors.fill: clockItem
        enabled: !DeskWidgets.editing
        acceptedButtons: Qt.RightButton
        onClicked: DeskWidgets.arrange(true)
      }
    }
  }

  // ---------------------------------------------------------- lyrics
  LazyLoader {
    id: lyricsLoader
    active: root.cfg.desktopLyrics.enabled && !root.cfg.desktopLyrics.overlay && !root.restacking && (!root.cfg.visualiser.enabled || visLoader.item !== null)

    PanelWindow {
      id: lyricsWin
      readonly property var pos: LM.lyricsPos(
        CM, root.cfg.desktopLyrics.x, root.cfg.desktopLyrics.y, root.cfg.desktopLyrics.position,
        root.screen.width, root.screen.height,
        Math.ceil(lyricsItem.implicitWidth), Math.ceil(lyricsItem.implicitHeight),
        root.clockMargin, root.barPos, root.barExtra, root.area
      )
      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-lyrics"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {
        x: !DeskWidgets.editing && lyricsItem.shown ? root.shadowPad : 0
        y: !DeskWidgets.editing && lyricsItem.shown ? root.shadowPad : 0
        width: !DeskWidgets.editing && lyricsItem.shown ? Math.ceil(lyricsItem.implicitWidth) : 0
        height: !DeskWidgets.editing && lyricsItem.shown ? Math.ceil(lyricsItem.implicitHeight) : 0
      }
      anchors { top: true; left: true }
      margins { top: lyricsWin.pos.y - root.shadowPad; left: lyricsWin.pos.x - root.shadowPad }
      implicitWidth: Math.ceil(lyricsItem.implicitWidth) + root.shadowPad * 2
      implicitHeight: Math.ceil(lyricsItem.implicitHeight) + root.shadowPad * 2

      DesktopLyrics {
        id: lyricsItem
        anchors.fill: parent
        anchors.margins: root.shadowPad
        suppressed: DeskWidgets.editing
        coveredFullscreen: root.hasFullscreen
        coveredTiled: root.hasTiled
      }
      MouseArea {
        anchors.fill: lyricsItem
        enabled: !DeskWidgets.editing && lyricsItem.shown
        acceptedButtons: Qt.RightButton
        onClicked: DeskWidgets.arrange(true)
      }
    }
  }

  LazyLoader {
    id: lyricsOverlayLoader
    active: root.cfg.desktopLyrics.enabled && root.cfg.desktopLyrics.overlay

    PanelWindow {
      id: lyricsOverlayWin
      readonly property var pos: LM.lyricsPos(
        CM, root.cfg.desktopLyrics.x, root.cfg.desktopLyrics.y, root.cfg.desktopLyrics.position,
        root.screen.width, root.screen.height,
        Math.ceil(lyricsOverlayItem.implicitWidth), Math.ceil(lyricsOverlayItem.implicitHeight),
        root.clockMargin, root.barPos, root.barExtra, root.area
      )
      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-lyrics-overlay"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}
      anchors { top: true; left: true }
      margins { top: lyricsOverlayWin.pos.y - root.shadowPad; left: lyricsOverlayWin.pos.x - root.shadowPad }
      implicitWidth: Math.ceil(lyricsOverlayItem.implicitWidth) + root.shadowPad * 2
      implicitHeight: Math.ceil(lyricsOverlayItem.implicitHeight) + root.shadowPad * 2

      DesktopLyrics {
        id: lyricsOverlayItem
        anchors.fill: parent
        anchors.margins: root.shadowPad
        suppressed: DeskWidgets.editing
        coveredFullscreen: root.hasFullscreen
        coveredTiled: root.hasTiled
      }
    }
  }

  // --------------------------------------------------------- widgets
  // Created after the visualiser, as the clock is.
  LazyLoader {
    id: widgetLoader
    active: root.widgetsLayerWanted && !root.restacking && (!root.cfg.visualiser.enabled || visLoader.item !== null)
    WidgetLayer {
      screen: root.screen
      zoneLeft: root.zoneLeft
      zoneRight: root.zoneRight
      zoneTop: root.zoneTop
      zoneBottom: root.zoneBottom
      barPos: root.barPos
      clockMargin: root.clockMargin
      barExtra: root.barExtra
      covered: !root.allFloating
      onDrawerRequested: (name, arg) => root.drawerRequested(name, arg)
    }
  }

  // ------------------------------------------------------- visualiser
  // Caelestia Visualiser.shouldBeActive: with auto-hide, only while every
  // window on the monitor's workspace floats (an empty one included).
  readonly property bool visWanted: {
    if (!cfg.visualiser.enabled) return false
    return !cfg.visualiser.autoHide || allFloating
  }
  readonly property var wsToplevels: {
    const ws = monitor ? monitor.activeWorkspace : null
    return ws && ws.toplevels ? ws.toplevels.values : []
  }
  readonly property bool hasFullscreen: wsToplevels.some(t => Boolean(t && t.lastIpcObject && t.lastIpcObject.mapped !== false && t.lastIpcObject.fullscreen))
  readonly property bool hasTiled: wsToplevels.some(t => Boolean(t && t.lastIpcObject && t.lastIpcObject.mapped !== false && !t.lastIpcObject.floating && !t.lastIpcObject.fullscreen))
  readonly property bool allFloating: wsToplevels.every(t => t.lastIpcObject && t.lastIpcObject.floating)
  // Kept full size through the slide-out, then parked.
  onVisWantedChanged: if (!visWanted) visLinger.restart()
  Timer { id: visLinger; interval: Tk.durations.defaultSpatial }
  readonly property bool visParked: !visWanted && !visLinger.running

  // `floating` lives in lastIpcObject, which Quickshell only refreshes on request.
  readonly property bool clockTracksFloating: {
    if (!cfg.desktopClock.enabled) return false
    const st = cfg.desktopClock.style
    const o = cfg.desktopClock.options
    if (st === "cookie") return !!o.constantlyRotate || o.secondHandStyle !== "hide"
    if (st === "pixel") return false
    return !!o.showSeconds
  }
  readonly property bool tracksFloating: Preset.snowing || (cfg.visualiser.enabled && cfg.visualiser.autoHide) || (DeskWidgets.on && cfg.desktopWidgets.hideWithWindows) || (cfg.desktopLyrics.enabled && (cfg.desktopLyrics.autoHideFullscreen || cfg.desktopLyrics.autoHideTiled)) || clockTracksFloating
  onTracksFloatingChanged: if (tracksFloating) Hyprland.refreshToplevels()
  Component.onCompleted: { if (tracksFloating) Hyprland.refreshToplevels(); syncSnow() }
  Connections {
    target: Hyprland
    enabled: root.tracksFloating
    function onRawEvent(e) {
      if (["changefloatingmode", "openwindow", "closewindow", "movewindow", "fullscreen", "workspace"].indexOf(e.name) >= 0) Hyprland.refreshToplevels()
    }
  }

  // ------------------------------------------------------------ snow
  // Winter's snow (Settings › Presets). Its window stays for as long as it is
  // snowing, so switching workspace never rebuilds or fades it: under a tiled
  // or fullscreen window the flakes slow to a stop (and cost nothing), and an
  // emptied workspace finds them already there. It fades only as the preset
  // goes on or off. It takes no input and may lie over or under the clock, so
  // unlike the visualiser it never has the clock re-created.
  readonly property bool snowCovered: !allFloating || hasFullscreen
  property bool snowUp: false
  function syncSnow() {
    if (Preset.snowing) { snowLinger.stop(); snowUp = true }
    else if (snowUp) snowLinger.restart()
  }
  Connections { target: Preset; function onSnowingChanged() { root.syncSnow() } }
  Timer { id: snowLinger; interval: Tk.durations.defaultEffects + 50; onTriggered: root.snowUp = false }

  LazyLoader {
    active: root.snowUp

    PanelWindow {
      id: snowWin

      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-snow"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}
      anchors { top: true; bottom: true; left: true; right: true }

      // Created clear, so it fades in.
      property bool entered: false
      property bool vertSlide: false
      readonly property int activeWsId: root.monitor && root.monitor.activeWorkspace ? root.monitor.activeWorkspace.id : 0
      property int lastWsId: 0
      Component.onCompleted: {
        entered = true
        lastWsId = activeWsId
        animProbe.running = true
      }

      onActiveWsIdChanged: {
        if (lastWsId > 0 && activeWsId > 0 && activeWsId !== lastWsId) {
          const dir = activeWsId > lastWsId ? -1 : 1
          if (vertSlide) snowfall.gust(0, dir * 0.40)
          else snowfall.gust(dir * 0.65, 0)
        }
        lastWsId = activeWsId
      }

      // Check Hyprland's workspace animation style once while snow is up.
      Process {
        id: animProbe
        command: ["hyprctl", "animations", "-j"]
        stdout: StdioCollector {
          onStreamFinished: {
            try {
              const data = JSON.parse(String(text))
              const list = Array.isArray(data) && Array.isArray(data[0]) ? data[0] : (Array.isArray(data) ? data : [])
              const ws = list.find(a => a && a.name === "workspaces")
              snowWin.vertSlide = !!(ws && typeof ws.style === "string" && ws.style.indexOf("vert") >= 0)
            } catch (e) {
              snowWin.vertSlide = false
            }
          }
        }
      }
      Connections {
        target: Hyprland
        function onRawEvent(e) {
          if (e.name === "configreloaded" && !animProbe.running) animProbe.running = true
        }
      }

      Snowfall {
        id: snowfall
        anchors.fill: parent
        anchors.bottomMargin: root.zoneBottom
        running: !root.snowCovered
        amount: Preset.amount
        drift: Tk.px(18) * (0.45 + 0.55 * Preset.amount)
        opacity: snowWin.entered && Preset.snowing ? 1 : 0
        Behavior on opacity { Anim { type: "effects" } }
      }
    }
  }

  LazyLoader {
    id: visLoader
    active: root.cfg.visualiser.enabled

    PanelWindow {
      id: visWin

      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-visualiser"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      // On the bottom edge most styles only reach part of the way up.
      readonly property real inner: root.screen.height - root.zoneTop - root.zoneBottom
      readonly property real reach: VM.reach(root.cfg.visualiser.style, root.cfg.visualiser.position, root.cfg.visualiser.heightScale, inner)
      anchors { bottom: true; left: true; right: true }
      implicitHeight: root.visParked ? 1 : reach >= inner ? root.screen.height : Math.ceil(reach + root.zoneBottom)

      // Created hidden, so it slides in like Caelestia's does.
      property bool entered: false
      Component.onCompleted: {
        entered = true
        root.restackClock()
      }

      Visualiser {
        visible: !root.visParked
        anchors.fill: parent
        screenHeight: root.screen.height
        innerHeight: visWin.inner
        zoneLeft: root.zoneLeft
        zoneRight: root.zoneRight
        zoneBottom: root.zoneBottom
        shown: visWin.entered && root.visWanted
      }
    }
  }
}
