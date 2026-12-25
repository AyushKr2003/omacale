pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// The profile picture, ~/.face: the dashboard, the lock screen and the user
// card show it, and the dashboard's picker and Settings' Shell assets page
// change it (Caelestia's facePicker, dashboard/Wrapper.qml: a copy of the
// chosen image).
QtObject {
  id: root

  readonly property string path: Quickshell.env("HOME") + "/.face"
  property bool there: false
  property int revision: 0
  // Replaced under the same name: another query, so it is read again.
  readonly property url source: "file://" + path + (revision ? "?v=" + revision : "")
  function check() { if (!look.running) look.running = true }

  function set(file) {
    if (copy.running || !file) return
    copy.src = file
    // Picking ~/.face itself: nothing to copy, and cp would fail on it.
    if (file === path) { notify(true); return }
    copy.command = ["cp", "-f", "--", file, path]
    copy.running = true
  }
  // To the trash, since it may be the only copy there is.
  function clear() { if (!trash.running) trash.running = true }

  function short(file) {
    const home = Quickshell.env("HOME") + "/"
    return file.startsWith(home) ? "~/" + file.slice(home.length) : file
  }
  function notify(ok) {
    const shown = short(copy.src)
    Quickshell.execDetached(ok
      ? ["notify-send", "-a", "Omacale", "-u", "low", "-h", "STRING:image-path:" + copy.src, "Profile picture changed", "Profile picture changed to " + shown]
      : ["notify-send", "-a", "Omacale", "-u", "critical", "Unable to change profile picture", "Failed to change profile picture to " + shown])
  }

  property Process look: Process {
    command: ["sh", "-c", 'test -f "$1"', "sh", root.path]
    onExited: code => root.there = code === 0
  }
  property Process copy: Process {
    property string src: ""
    onExited: code => {
      if (code === 0) { root.there = true; root.revision++ }
      root.notify(code === 0)
    }
  }
  property Process trash: Process {
    command: ["gio", "trash", "--", root.path]
    onExited: code => {
      if (code === 0) { root.there = false; root.revision++ }
      else Toaster.toast("Picture not removed", "~/.face could not be moved to the trash", "error", Toaster.error)
    }
  }
}
