pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../core/FocusMath.js" as M
import ".."

// The fork's services/ScreenTime.qml: how long each app was the focused one,
// per day, in $XDG_STATE_HOME/omacale/screentime.json (its format). Kept for
// 30 days, and never leaves the computer.
//
// The fork counts every second, always. Here nothing is kept unless the
// dashboard's Focus tab is on (and focus.screenTime), and time is added when
// the app changes rather than by a one-second timer. It stops while the
// screen is locked or nobody is there; a playing video, which holds off
// idling, still counts. The fork's app limits aren't ported.
QtObject {
  id: root

  readonly property bool on: Config.loaded && Config.o.dashboard.tabs.focus && Config.o.focus.screenTime
  property bool ready: false
  property bool dirty: false
  property var days: ({})
  property var rest: ({})

  readonly property bool locked: Object.keys(LockFx.screens).some(n => !LockFx.screens[n].playing)
  readonly property string focused: {
    const t = Sys.activeToplevel
    return String((t && t.wayland ? t.wayland.appId : "") || "").trim().toLowerCase()
  }
  readonly property string counting: !on || !ready || locked || idle.isIdle || /quickshell/.test(focused) ? "" : focused

  property string app: ""
  property double since: 0
  onCountingChanged: { mark(); app = counting; since = Date.now() }

  // Adds the time since the last call to the app it was spent in. Far more
  // than the timer's step means the computer slept.
  function mark() {
    if (app === "") return
    const now = Date.now(), secs = Math.floor((now - since) / 1000)
    if (secs > 0 && secs <= 60) {
      days = M.used(days, M.key(new Date()), app, secs)
      dirty = true
    }
    since = secs > 60 || secs < 0 ? now : since + secs * 1000
  }
  function flush() {
    mark()
    if (!ready || !dirty) return
    dirty = false
    days = M.pruned(days, new Date(), 30)
    file.setText(JSON.stringify(Object.assign({}, rest, { version: 1, days: days }), null, 2))
  }
  Component.onDestruction: flush()

  function name(cls) {
    const e = DesktopEntries.heuristicLookup(cls)
    return e && e.name ? e.name : cls.split(".").pop().split(/[-_]+/).map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ")
  }
  function icon(cls) {
    const e = DesktopEntries.heuristicLookup(cls)
    return IconFiles.source(e && e.icon ? e.icon : cls, "")
  }

  property Timer ticker: Timer { interval: 30000; repeat: true; running: root.app !== ""; onTriggered: root.mark() }
  // From the first unsaved second, whatever is focused by then.
  property Timer saver: Timer { interval: 60000; running: root.dirty; onTriggered: root.flush() }
  property IdleMonitor idle: IdleMonitor { enabled: root.on; timeout: 120; respectInhibitors: true }

  property FileView file: FileView {
    // FocusLedger makes the directory.
    path: root.on && FocusLedger.ready ? FocusLedger.dir + "/screentime.json" : ""
    atomicWrites: true
    printErrors: false
    onLoaded: {
      if (root.ready || path === "") return
      try {
        const d = text().trim() === "" ? {} : JSON.parse(text())
        if (typeof d !== "object" || d === null || Array.isArray(d)) throw new Error("not screen time")
        root.rest = d
        root.days = d.days || {}
        root.ready = true
      } catch (e) { console.warn("Omacale: screentime.json is unreadable, leaving it alone:", e) }
    }
    onLoadFailed: err => { if (path !== "" && err === FileViewError.FileNotFound) root.ready = true }
  }
}
