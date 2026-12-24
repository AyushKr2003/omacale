import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../.."

// Caelestia modules/background/Background.qml, minus the wallpaper (Omarchy's
// background plugin draws that): the desktop clock, the
// widgets and the audio visualiser, drawn on Hyprland's `bottom` layer, above the wallpaper and below windows.
//
// Caelestia puts both in one full-screen window, which costs a few full-screen
// buffers for its whole life. Here each is a window of its own, sized to what
// it draws: the clock is a card, and the visualiser is the bottom 40% of the
// screen while it shows and a 1px strip while it is auto-hidden. With both off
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
  signal dashboardRequested(string tab)
  readonly property var cfg: Config.o.background
  readonly property var monitor: Hyprland.monitorFor(screen)

  // What each screen edge reserves: the frame's border, or the bar's zone.
  readonly property real zoneLeft: barPos === "left" ? barZone : Tk.border
  readonly property real zoneRight: barPos === "right" ? barZone : Tk.border
  readonly property real zoneTop: barPos === "top" ? barZone : Tk.border
  readonly property real zoneBottom: barPos === "bottom" ? barZone : Tk.border

  // ------------------------------------------------------------ clock
  // Room around the card for the drop shadow to spread into.
  readonly property int shadowPad: Tk.padding.extraLargeIncreased
  // Caelestia's clockLoader margins, measured from the screen edges.
  readonly property int clockMargin: Tk.padding.extraLargeIncreased
  // The bar's own breadth, kept clear on its edge whether or not it is shown.
  readonly property int barExtra: Tk.barInner + Math.max(Tk.padding.small, Tk.border)

  property bool restacking: false
  function restackClock() {
    if (!clockLoader.item && !DeskWidgets.on) return
    restacking = true
    Qt.callLater(() => restacking = false)
  }

  LazyLoader {
    id: clockLoader
    active: root.cfg.desktopClock.enabled && !root.restacking && (!root.cfg.visualiser.enabled || visLoader.item !== null)

    PanelWindow {
      id: clockWin

      readonly property string pos: root.cfg.desktopClock.position
      readonly property bool atTop: pos.indexOf("top") === 0
      readonly property bool atBottom: pos.indexOf("bottom") === 0
      readonly property bool atLeft: pos.endsWith("left")
      readonly property bool atRight: pos.endsWith("right")

      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-clock"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      // An axis left unanchored centres the window on it, which is
      // Caelestia's *-center / middle-* placement.
      anchors { top: clockWin.atTop; bottom: clockWin.atBottom; left: clockWin.atLeft; right: clockWin.atRight }
      margins {
        top: root.clockMargin - root.shadowPad + (root.barPos === "top" ? root.barExtra : 0)
        bottom: root.clockMargin - root.shadowPad + (root.barPos === "bottom" ? root.barExtra : 0)
        left: root.clockMargin - root.shadowPad + (root.barPos === "left" ? root.barExtra : 0)
        right: root.clockMargin - root.shadowPad + (root.barPos === "right" ? root.barExtra : 0)
      }

      implicitWidth: Math.ceil(clockItem.implicitWidth) + root.shadowPad * 2
      implicitHeight: Math.ceil(clockItem.implicitHeight) + root.shadowPad * 2

      DesktopClock {
        id: clockItem
        anchors.fill: parent
        anchors.margins: root.shadowPad
      }
    }
  }

  // --------------------------------------------------------- widgets
  // Created after the visualiser, as the clock is.
  LazyLoader {
    active: DeskWidgets.on && !root.restacking && (!root.cfg.visualiser.enabled || visLoader.item !== null)
    WidgetLayer {
      screen: root.screen
      zoneLeft: root.zoneLeft
      zoneRight: root.zoneRight
      zoneTop: root.zoneTop
      zoneBottom: root.zoneBottom
      covered: !root.allFloating
      onDashboardRequested: tab => root.dashboardRequested(tab)
    }
  }

  // ------------------------------------------------------- visualiser
  // Caelestia Visualiser.shouldBeActive: with auto-hide, only while every
  // window on the monitor's workspace floats (an empty one included).
  readonly property bool visWanted: {
    if (!cfg.visualiser.enabled) return false
    return !cfg.visualiser.autoHide || allFloating
  }
  readonly property bool allFloating: {
    const ws = monitor ? monitor.activeWorkspace : null
    const tl = ws && ws.toplevels ? ws.toplevels.values : []
    return tl.every(t => t.lastIpcObject && t.lastIpcObject.floating)
  }
  // Kept full size through the slide-out, then parked.
  onVisWantedChanged: if (!visWanted) visLinger.restart()
  Timer { id: visLinger; interval: Tk.durations.defaultSpatial }
  readonly property bool visParked: !visWanted && !visLinger.running

  // `floating` lives in lastIpcObject, which Quickshell only refreshes on request.
  readonly property bool tracksFloating: (cfg.visualiser.enabled && cfg.visualiser.autoHide) || (DeskWidgets.on && cfg.desktopWidgets.hideWithWindows)
  onTracksFloatingChanged: if (tracksFloating) Hyprland.refreshToplevels()
  Component.onCompleted: if (tracksFloating) Hyprland.refreshToplevels()
  Connections {
    target: Hyprland
    enabled: root.tracksFloating
    function onRawEvent(e) {
      if (["changefloatingmode", "openwindow", "closewindow", "movewindow"].indexOf(e.name) >= 0) Hyprland.refreshToplevels()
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

      // Caelestia's bars fill the screen inside the border and rise at most
      // 40% of that, so only the bottom of the screen is ever drawn on.
      anchors { bottom: true; left: true; right: true }
      implicitHeight: root.visParked ? 1 : Math.ceil((root.screen.height - root.zoneTop - root.zoneBottom) * 0.4 + root.zoneBottom)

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
        innerHeight: root.screen.height - root.zoneTop - root.zoneBottom
        zoneLeft: root.zoneLeft
        zoneRight: root.zoneRight
        zoneBottom: root.zoneBottom
        shown: visWin.entered && root.visWanted
      }
    }
  }
}
