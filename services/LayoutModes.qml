pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".."

// Omarchy's per-workspace layout: "dwindle" (tiling), "scrolling" or
// "floating", for the focused workspace cell (bar.workspaces.focusedShape).
// Hyprland reports only the tiled layout, and floating is not one, so the mode
// comes from omarchy-hyprland-workspace-layout-current, which reads the file
// the layout toggle (Super+L) writes.
//
// Read once per workspace and cached, as Omarchy's own workspaces widget does:
// a layout only changes through the layout commands, which call
// `omarchy-shell omarchy.workspaces refresh`, or a config reload.
QtObject {
  id: root

  // Workspace id -> mode ("" when it couldn't be read). Replaced, never
  // mutated, so bindings re-run.
  property var modes: ({})
  // Ids still to read. Changed in place: nothing binds to it, and modeOf()
  // adds to it from inside bindings.
  property var wanted: []
  property int generation: 0
  property bool again: false

  // The workspace's mode, or "" until it has been read.
  function modeOf(id) {
    const m = modes[id]
    if (m !== undefined) return m
    if (id > 0 && wanted.indexOf(id) < 0) {
      wanted.push(id)
      Qt.callLater(root.read)
    }
    return ""
  }

  function refresh() {
    for (const k of Object.keys(modes)) {
      const id = Number(k)
      if (wanted.indexOf(id) < 0) wanted.push(id)
    }
    generation++
    read()
  }

  function read() {
    if (proc.running) { again = true; return }
    if (!wanted.length) return
    proc.ids = wanted.slice()
    proc.gen = generation
    proc.command = ["bash", "-c",
      'for id in "$@"; do printf "%s %s\\n" "$id" "$(omarchy-hyprland-workspace-layout-current "$id")"; done',
      "layout-modes"].concat(proc.ids.map(String))
    proc.running = true
  }

  // Omarchy's layout cycle, as Super+L runs it. It acts on the focused
  // workspace, so a click on another monitor's bar focuses that monitor
  // first, as Omarchy's own widget does. The toggle then asks for the
  // refresh below.
  function cycle(monitor) {
    if (monitor && !monitor.focused)
      Quickshell.execDetached(["bash", "-c", 'hyprctl dispatch "$1" >/dev/null && omarchy-hyprland-workspace-layout-toggle',
        "layout-cycle", "hl.dsp.focus({ monitor = " + Sys.luaStr(monitor.name) + " })"])
    else Quickshell.execDetached(["omarchy-hyprland-workspace-layout-toggle"])
  }

  property Process proc: Process {
    property var ids: []
    property int gen: 0
    stdout: StdioCollector {
      onStreamFinished: {
        // Started before a refresh, so it may predate the change: refresh()
        // already asked for another read, which keeps these ids wanted.
        if (root.proc.gen !== root.generation) return
        const got = {}
        for (const line of text.split("\n")) {
          const p = line.trim().split(/\s+/)
          if (p.length === 2) got[p[0]] = p[1]
        }
        const next = Object.assign({}, root.modes)
        let changed = false
        for (const id of root.proc.ids) {
          // "" (no answer) is kept too, so a missing command isn't re-run on
          // every binding update; the next refresh asks again.
          const m = got[id] || ""
          if (next[id] !== m) { next[id] = m; changed = true }
          const i = root.wanted.indexOf(id)
          if (i >= 0) root.wanted.splice(i, 1)
        }
        if (changed) root.modes = next
      }
    }
    // Deferred: the process still reports running while it signals exit.
    onExited: if (root.again) { root.again = false; Qt.callLater(root.read) }
  }

  // Omarchy's layout toggle asks its bar's workspaces widget to re-read the
  // mode. With Omacale as the bar that widget isn't loaded, so answer for it.
  property IpcHandler ipc: IpcHandler {
    target: "omarchy.workspaces"
    function refresh(): void { root.refresh() }
  }

  property Connections hyprConn: Connections {
    target: Hyprland
    function onRawEvent(e) {
      if (e.name === "configreloaded") root.refresh()
    }
  }
}
