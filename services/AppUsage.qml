pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../core/LauncherSearch.js" as LS
import ".."

// How often each app was launched from the launcher, kept so that "rank by
// use" can put the ones opened most first among results that are otherwise
// equal. $XDG_STATE_HOME/omacale/appusage.json: app ids and counts, nothing
// else, written whole and atomically. It never leaves the computer.
//
// While Settings › Launcher › Rank by use is off the file is neither read nor
// written, and nothing is counted; turning it off forgets the counts held in
// memory, not the file, so turning it on again picks up where it left off.
QtObject {
  id: root

  readonly property string dir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omacale"
  readonly property bool on: Config.loaded && !!Config.o.launcher.rankByUse
  property bool dirMade: false
  property bool ready: false
  property var counts: ({})

  onOnChanged: {
    if (on) return
    dirMade = false
    ready = false
    counts = ({})
  }

  // Counted from the launcher's results and from the Omarchy menu's app rows.
  function record(id) {
    if (!on || !ready || !id) return
    counts = LS.bumpUsage(counts, String(id))
    save()
  }
  function clear() {
    if (!on || !ready) return
    counts = ({})
    save()
  }
  function save() { file.setText(LS.usageJson(counts)) }

  property Process mkdir: Process {
    running: root.on && !root.dirMade
    command: ["mkdir", "-p", root.dir]
    onExited: root.dirMade = true
  }
  property FileView file: FileView {
    path: root.on && root.dirMade ? root.dir + "/appusage.json" : ""
    atomicWrites: true
    printErrors: false
    onLoaded: { root.counts = LS.parseUsage(text()); root.ready = true }
    onLoadFailed: err => { if (path !== "" && err === FileViewError.FileNotFound) root.ready = true }
  }
}
