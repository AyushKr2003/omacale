import QtQuick
import QtQuick.Layouts
import "../../.."

// A surface-container card of the fork's popouts. Its children are laid out
// in a column inside the padding; the card is as tall as they are.
Rectangle {
  id: root
  default property alias content: col.data
  property alias spacing: col.spacing

  Layout.fillWidth: true
  implicitHeight: col.implicitHeight + Tk.padding.medium * 2
  radius: Tk.rounding.large
  color: Colours.m3surfaceContainer

  ColumnLayout {
    id: col
    anchors.fill: parent
    anchors.margins: Tk.padding.medium
    spacing: Tk.spacing.medium
  }
}
