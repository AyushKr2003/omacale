import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../.."

// Wallpaper & style › Wallpaper. The fork's rows there are about its own
// wallpaper engine; Omarchy's has a next one, and opening animations.
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  property bool intros: true
  property bool canIntro: false     // older Omarchy has no such command
  spacing: Tk.spacing.extraSmall / 2

  Process {
    id: status
    running: true
    command: ["sh", "-c", "command -v omarchy-theme-bg-intro >/dev/null || exit 3; exec omarchy-theme-bg-intro status"]
    onExited: code => { root.canIntro = code === 0 || code === 1; root.intros = code === 0 }
  }
  RowButton {
    first: true
    last: !root.canIntro
    text: "Next wallpaper"
    subtext: "The theme's own, one after the other"
    trailingIcon: "skip_next"
    onClicked: Sys.run("omarchy-theme-bg-next")
  }
  RowToggle {
    visible: root.canIntro
    last: true
    Layout.fillWidth: true
    text: "Wallpaper intros"
    subtext: "Play a wallpaper's opening animation, if it has one"
    checked: root.intros
    onToggled: c => { root.intros = c; Quickshell.execDetached(["omarchy-theme-bg-intro", c ? "enable" : "disable"]) }
  }
}
