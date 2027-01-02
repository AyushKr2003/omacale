pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Caelestia services/Wallpapers.qml (+ the launcher's Schemes service), backed
// by Omarchy: the current theme's backgrounds (omarchy-theme-bg-set) and the
// installed themes (omarchy-theme-set). Lists come from scripts/switcher.sh.
QtObject {
  id: root

  readonly property string script: Qt.resolvedUrl("../scripts/switcher.sh").toString().replace("file://", "")
  property var walls: []          // [{ key: path, thumb, label }]
  property string currentWall: ""
  property var themes: []         // [{ key: name, thumb: preview, label }]
  property string currentTheme: ""

  // Read only the requested list. Coalesce changes during each scan
  // independently so a theme switch cannot leave stale thumbnails.
  function reload(kind) {
    const proc = kind === "themes" ? themeProc : wallProc
    if (proc.running) proc.pending = true
    else proc.running = true
  }
  function reloadDone(proc) {
    if (!proc.pending) return
    proc.pending = false
    proc.running = true
  }

  // The backgrounds belong to the current Omarchy theme: re-list them when it
  // changes, even with the carousel open. Debounced, as omarchy-theme-set
  // writes theme.name before it has finished swapping the theme directory.
  property FileView themeWatcher: FileView {
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme.name"
    watchChanges: true
    printErrors: false
    onFileChanged: root.themeTimer.restart()
  }
  property Timer themeTimer: Timer {
    interval: 800
    onTriggered: { root.reload("wallpapers"); root.reload("themes") }
  }

  // The current background, kept live while something showing it is open
  // (Settings' wallpaper card holds it): Omarchy changes it by retargeting
  // the current/background symlink -- Next wallpaper, a keybind, the
  // picker -- and no file watch sees a symlink being replaced, so it is read
  // as Omarchy's own background plugin does, by polling readlink.
  property int currentHolds: 0
  function holdCurrent() { currentHolds++; refreshCurrent() }
  function releaseCurrent() { currentHolds = Math.max(0, currentHolds - 1) }
  function refreshCurrent() { if (!currentProc.running) currentProc.running = true }
  // The shell's own colours need it too (WallLuminance), for as long as they
  // do, and can wait a little longer.
  readonly property bool watched: Colours.followWallpaper || Colours.transparent
  onWatchedChanged: if (watched) refreshCurrent()
  property Timer currentPoll: Timer {
    interval: root.currentHolds > 0 ? 500 : Colours.followWallpaper ? 2000 : 5000
    repeat: true
    running: root.currentHolds > 0 || root.watched
    onTriggered: root.refreshCurrent()
  }
  property Process currentProc: Process {
    command: ["readlink", "-f", Quickshell.env("HOME") + "/.local/state/omarchy/current/background"]
    stdout: StdioCollector {
      onStreamFinished: {
        const path = text.trim()
        // A live preview retargets the link too; stopPreview restores currentWall.
        if (path && path !== root.currentWall && !root.previewPath && !root.settle.running) root.currentWall = path
      }
    }
  }
  // omarchy-theme-bg-set takes a moment to move the link: a read in between
  // would hand back the wallpaper just left, and its colours with it.
  property Timer settle: Timer { interval: 1500 }
  function url(path) { return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "" }
  // Thumbnail of the current background (videos have no image of their own).
  readonly property string currentThumb: {
    const w = walls.find(x => x.key === currentWall)
    return w ? w.thumb : isVideo(currentWall) ? "" : currentWall
  }
  function isVideo(path) { return /\.(mp4|m4v|mov|webm|mkv|avi)$/i.test(path) }
  function label(path) { return path.split("/").pop().replace(/\.[^.]+$/, "").replace(/^\d+-/, "").replace(/[-_]/g, " ") }

  // Live preview on the Omarchy background while the carousel scrolls, as
  // Caelestia's Wallpapers.preview. Videos are skipped: decoding one per step
  // is too heavy. The debounce keeps a fast scroll to one IPC call.
  property string previewPath: ""
  function preview(path) {
    if (isVideo(path) || path === previewPath) return
    previewPath = path
    previewTimer.restart()
  }
  function stopPreview() {
    previewTimer.stop()
    if (previewPath && previewPath !== currentWall && currentWall)
      Quickshell.execDetached(["omarchy-shell", "-q", "background", "set", currentWall])
    if (previewPath) settle.restart()
    previewPath = ""
  }
  property Timer previewTimer: Timer {
    interval: 120
    onTriggered: if (root.previewPath) Quickshell.execDetached(["omarchy-shell", "-q", "background", "set", root.previewPath])
  }

  function setWallpaper(path) {
    previewTimer.stop()
    const previewed = path === previewPath
    previewPath = ""
    settle.restart()
    currentWall = path
    // Newer Omarchy leaves the link to its shell, which skips a background it
    // is already showing -- as it does one just previewed here. The link would
    // stay on the old one, and the pick be gone at the next start.
    if (previewed)
      Quickshell.execDetached(["sh", "-c", 'omarchy-theme-bg-set "$1" && [ "$(readlink -f "$2")" != "$(readlink -f "$1")" ] && ln -nsf -- "$1" "$2"',
        "bg-set", path, Quickshell.env("HOME") + "/.local/state/omarchy/current/background"])
    else Quickshell.execDetached(["omarchy-theme-bg-set", path])
  }
  function setTheme(name) {
    currentTheme = name
    Quickshell.execDetached(["bash", "-c", 'omarchy-theme-set "$1" >/dev/null 2>&1', "theme-set", name])
  }

  property Process wallProc: Process {
    property bool pending: false
    command: ["bash", root.script, "walls"]
    onExited: root.reloadDone(root.wallProc)
    stdout: StdioCollector {
      onStreamFinished: {
        const out = []
        for (const line of text.split("\n")) {
          if (line.startsWith("current:")) { root.currentWall = line.slice(8); continue }
          const [path, thumb] = line.split("\t")
          if (path) out.push({ key: path, thumb: thumb || path, label: root.label(path) })
        }
        if (JSON.stringify(out) !== JSON.stringify(root.walls)) root.walls = out
      }
    }
  }
  property Process themeProc: Process {
    property bool pending: false
    command: ["bash", root.script, "themes"]
    onExited: root.reloadDone(root.themeProc)
    stdout: StdioCollector {
      onStreamFinished: {
        const out = []
        for (const line of text.split("\n")) {
          if (line.startsWith("current:")) { root.currentTheme = line.slice(8); continue }
          const [name, lbl, preview] = line.split("\t")
          if (name) out.push({ key: name, thumb: preview || "", label: lbl || name })
        }
        if (JSON.stringify(out) !== JSON.stringify(root.themes)) root.themes = out
      }
    }
  }

  // Omacale no longer touches Omarchy's menu; drop the route block an older
  // version may have left in omarchy-menu.jsonc (a no-op when there is none).
  Component.onCompleted: {
    if (watched) refreshCurrent()
    Quickshell.execDetached(["bash", script, "menu", "off"])
  }
}
