import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/WidgetGrid.js" as G

// The widget list of the fork's nexus/pages/background/DesktopWidgetsPage.
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  spacing: Tk.spacing.extraSmall / 2
  z: 1

  ListEditor {
    ids: DeskWidgets.entries.filter(G.known).map(e => e.id)
    labelFor: id => G.nameOf(DeskWidgets.byId[id], DeskWidgets.entries)
    isOn: id => !!DeskWidgets.byId[id] && DeskWidgets.byId[id].enabled !== false
    onItemMoved: (from, to) => DeskWidgets.reorder(from, to)
    onItemRemoved: id => DeskWidgets.remove(id)
    onItemToggled: (id, on) => DeskWidgets.patch(id, { enabled: on })
  }
  DialogSelectButton {
    settings: root.settings
    icon: "add"
    label: "Add widget"
    header: "Add a widget"
    acceptLabel: "Add"
    options: G.addable(DeskWidgets.entries).map(t => ({ id: t, label: G.TYPES[t].name || G.TYPES[t].label }))
    onChosen: id => DeskWidgets.insert(id)
  }
}
