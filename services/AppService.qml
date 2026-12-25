pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// The installed-application list, filtered exactly as Omarchy filters its own.
//
// Quickshell's DesktopEntries only exposes `noDisplay`, so Omacale listed
// entries the Omarchy menu never shows. Omarchy's AppLibrary drops three more
// classes of entry: `Hidden=true`, an `OnlyShowIn` that does not name this
// desktop, and a `NotShowIn` that does -- which is what hides the GNOME/KDE
// -only entries that were showing up in the launcher.
//
// Per the engine rule, none of that is reimplemented here: this runs Omarchy's
// own `shell/services/desktop-entries.sh` (or `hidden-entries.sh` on older
// Omarchy) and reads its own `launcher.hides`, so the two lists cannot drift
// when Omarchy changes the rules.
QtObject {
  id: root

  readonly property string omarchyPath: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"

  // Desktop ids Omarchy hides. Kept as maps so lookup stays O(1) over a list
  // that is rebuilt on every keystroke in the launcher.
  property var desktopHidden: ({})     // from desktop-entries.sh (or hidden-entries.sh)
  property var configuredHidden: ({})  // from default/omarchy/launcher.hides

  function normalizeId(id) {
    let v = String(id || "").trim()
    if (v.slice(-8) === ".desktop") v = v.slice(0, -8)
    return v
  }

  // Omarchy's AppLibrary.isHiddenEntry, plus the noDisplay that Quickshell
  // already gives us.
  function hiddenByOmarchy(entry) {
    if (!entry || entry.noDisplay) return true
    const id = root.normalizeId(entry.id)
    return root.desktopHidden[id] === true || root.configuredHidden[id] === true
  }

  // Everything Omarchy would show. Settings › Apps › All apps lists this, so
  // an app Omacale itself hides is still reachable there to be un-hidden.
  readonly property var entries: {
    // Touch both maps so the binding re-runs when a scan lands.
    root.desktopHidden; root.configuredHidden
    return (DesktopEntries.applications.values || []).filter(e => !root.hiddenByOmarchy(e))
  }

  // What the launcher and the menu list: the above, minus Omacale's own
  // hidden-apps setting.
  readonly property var launchable: {
    const own = (Config.o.launcher && Config.o.launcher.hiddenApps) || []
    return root.entries.filter(e => own.indexOf(e.id) < 0)
  }

  // Every launch from the launcher goes through here, so "rank by use" counts
  // the ones in the results and the Omarchy menu's app rows alike. AppUsage
  // counts nothing while the setting is off.
  function launch(entry) {
    if (!entry) return
    AppUsage.record(entry.id)
    entry.execute()
  }

  // launcher.favouriteApps / hiddenApps, written as Settings › Apps › App
  // info does.
  function isIn(key, id) { return Array.from(Config.get(key) || []).indexOf(id) >= 0 }
  function setIn(key, id, on) {
    const l = Array.from(Config.get(key) || []).filter(a => a !== id)
    Config.set(key, on ? l.concat([id]) : l)
  }

  function loadIds(rawText) {
    const next = ({})
    const lines = String(rawText || "").split(/\n/)
    for (let i = 0; i < lines.length; i++) {
      const id = root.normalizeId(lines[i])
      if (id.length > 0) next[id] = true
    }
    return next
  }

  property string _scanOut: ""

  function hiddenIdFromLine(line) {
    const raw = String(line || "")
    const tab = raw.indexOf("\t")
    if (tab < 0) return root.normalizeId(raw)
    if (raw.slice(0, tab) === "hidden") return root.normalizeId(raw.slice(tab + 1))
    return ""
  }

  // desktop-entries.sh prints `hidden\t<id>` and `dock-click\t<mode>\t<id>`;
  // older hidden-entries.sh prints one bare id per line.
  function loadScanIds(rawText) {
    const next = ({})
    const lines = String(rawText || "").split(/\n/)
    for (let i = 0; i < lines.length; i++) {
      const id = root.hiddenIdFromLine(lines[i])
      if (id.length > 0) next[id] = true
    }
    return next
  }

  // Omarchy's warning, which applies verbatim here: this must run in a
  // non-login shell. A login shell sources the user's profile, and tools like
  // mise touch ~/.local/share on activation -- a directory the desktop-entry
  // watcher monitors -- so every scan would trigger the next one and pin a
  // core at idle. The argv form below never reads a profile.
  property Process scan: Process {
    // Pass both script paths and desktop names as argv (never interpolated).
    command: ["bash", "-c",
      'if [[ -f $1 ]]; then exec bash "$1" "$3"; elif [[ -f $2 ]]; then exec bash "$2" "$3"; fi',
      "bash",
      root.omarchyPath + "/shell/services/desktop-entries.sh",
      root.omarchyPath + "/shell/services/hidden-entries.sh",
      [Quickshell.env("XDG_CURRENT_DESKTOP"), Quickshell.env("XDG_SESSION_DESKTOP"), Quickshell.env("DESKTOP_SESSION")]
        .filter(v => String(v || "").length > 0).join(":")]
    stdout: SplitParser { onRead: line => root._scanOut += line + "\n" }
    onStarted: root._scanOut = ""
    // A missing or failed Omarchy leaves the map empty, which degrades to the
    // old noDisplay-only list rather than to an empty launcher.
    onExited: root.desktopHidden = root.loadScanIds(root._scanOut)
  }

  property FileView hides: FileView {
    path: root.omarchyPath + "/default/omarchy/launcher.hides"
    watchChanges: true
    printErrors: false
    onLoaded: root.configuredHidden = root.loadIds(text())
    onFileChanged: root.configuredHidden = root.loadIds(text())
    onLoadFailed: root.configuredHidden = ({})
  }

  // Omarchy rescans on the same signal: an install or removal changes the set
  // of .desktop files, and their OnlyShowIn/NotShowIn can only be read off disk.
  property Connections appsConn: Connections {
    target: DesktopEntries.applications
    function onValuesChanged() { root.scan.running = true }
  }

  Component.onCompleted: scan.running = true
}
