import QtQuick
import "../../.."

// The fork's "Edit on desktop" rows (nexus/pages/background): the clock, the
// lyrics and the widgets are arranged together. Settings makes way for them.
RowToggle {
  id: root
  checked: DeskWidgets.editing
  onToggled: c => {
    if (c) root.settings.closeRequested()
    DeskWidgets.arrange(c)
  }
}
