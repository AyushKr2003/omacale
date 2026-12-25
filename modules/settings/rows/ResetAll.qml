import QtQuick
import "../../.."

// The fork's "Reset ..." button at the end of a group of rows. What goes back
// is `row.keys`, all under `row.prefix` but `row.except`, or with
// `row.widgets` the places of the desktop widgets.
Item {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  readonly property var keys: row.keys ? row.keys : row.prefix
    ? Config.keysUnder(row.prefix).filter(k => !(row.except || []).some(e => k === row.prefix + "." + e)) : []
  readonly property bool changed: row.widgets ? DeskWidgets.anyPlaced : keys.some(k => !Config.isDefault(k))
  implicitHeight: button.implicitHeight + Tk.spacing.extraSmall

  IconTextButton {
    id: button
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    type: "tonal"
    isRound: true
    text: root.row.label
    disabled: !root.changed
    onClicked: {
      if (root.row.widgets) DeskWidgets.resetPositions()
      else for (const k of root.keys) Config.reset(k)
    }
  }
}
