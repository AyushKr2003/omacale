import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/WidgetGrid.js" as G

// Settings › Panels › Desktop: which widgets show, and the way to arrange
// them (Settings has to close for that).
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  readonly property var types: Object.keys(G.TYPES)
  spacing: Tk.spacing.extraSmall / 2

  RowButton {
    first: root.first
    icon: "drag_pan"
    text: "Arrange widgets"
    subtext: "Move, resize and restyle them on the desktop. A right click on a widget does the same"
    trailingIcon: "chevron_right"
    onClicked: { root.settings.closeRequested(); DeskWidgets.arrange(true) }
  }
  Repeater {
    model: root.types
    RowToggle {
      required property string modelData
      required property int index
      Layout.fillWidth: true
      last: root.last && index === root.types.length - 1
      text: G.TYPES[modelData].label
      checked: DeskWidgets.isOn(modelData)
      onToggled: c => DeskWidgets.setOn(modelData, c)
    }
  }
}
