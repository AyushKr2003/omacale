pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core/FocusMath.js" as M
import ".."

// The fork's services/FocusLedger.qml: how long was studied each day, and on
// what, in $XDG_STATE_HOME/omacale/focus_ledger.json (the fork's format, so
// its file can be dropped in). The arithmetic is core/FocusMath.js. Omarchy
// has nothing like it.
QtObject {
  id: root

  readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omacale"
  // A file that can't be read is left alone: nothing is written over it.
  property bool ready: false
  property bool dirty: false
  property var days: ({})
  // What else the file holds (the fork's countdowns, lastSubject, ...).
  property var rest: ({})
  property string todayKey: M.key(new Date())

  readonly property int thresholdSecs: Math.max(1, Config.o.focus.streakThresholdMins) * 60
  readonly property int todaySecs: M.secsOn(days, todayKey)
  readonly property int todaySessions: days[todayKey] && days[todayKey].sessions ? days[todayKey].sessions : 0
  readonly property int streak: { void todayKey; return M.streak(days, new Date(), thresholdSecs) }

  function add(subject, secs, sessions) {
    todayKey = M.key(new Date())
    days = M.added(days, todayKey, subject, secs, sessions || 0)
    dirty = true
  }
  function flush() {
    if (!ready || !dirty) return
    dirty = false
    file.setText(JSON.stringify(Object.assign({}, rest, { version: 1, days: days }), null, 2))
  }

  property Process mkdir: Process {
    running: true
    command: ["mkdir", "-p", root.dir]
    onExited: root.file.path = root.dir + "/focus_ledger.json"
  }
  property FileView file: FileView {
    atomicWrites: true
    printErrors: false
    onLoaded: {
      if (root.ready) return
      try {
        const d = text().trim() === "" ? {} : JSON.parse(text())
        if (typeof d !== "object" || d === null || Array.isArray(d)) throw new Error("not a ledger")
        root.rest = d
        // Whatever was timed before the file was read goes on top.
        const early = root.days
        root.days = d.days || {}
        root.ready = true
        for (const k in early)
          for (const s in early[k].subjects) root.days = M.added(root.days, k, s, early[k].subjects[s], 0)
      } catch (e) {
        console.warn("Omacale: focus_ledger.json is unreadable, leaving it alone:", e)
        Toaster.toast("Focus history unreadable", "New study time won't be saved until focus_ledger.json is fixed or removed", "error", Toaster.error)
      }
    }
    onLoadFailed: err => { if (err === FileViewError.FileNotFound) root.ready = true }
  }
  Component.onDestruction: flush()
}
