import QtQuick
import Quickshell.Io

// Omarchy's Suspend and Hibernate availability guards ("when" in
// omarchy-menu.jsonc). Until the probe answers, both count as available.
Item {
  id: root

  property bool canSuspend: true
  property bool canHibernate: true

  function probe() {
    proc.running = true
  }

  visible: false
  width: 0
  height: 0

  Process {
    id: proc
    command: ["bash", "-c", "omarchy-hibernation-available >/dev/null 2>&1 && echo h; omarchy-toggle-enabled suspend-off >/dev/null 2>&1 || echo s"]
    stdout: StdioCollector {
      onStreamFinished: {
        root.canHibernate = text.indexOf("h") >= 0
        root.canSuspend = text.indexOf("s") >= 0
      }
    }
  }
}
