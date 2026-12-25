import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/ListOrder.js" as L
import "../../../core/TabOrder.js" as TabOrder

// The tab list of the fork's nexus/pages/panels/DashboardPanel.qml.
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  readonly property var ids: TabOrder.IDS
  readonly property var names: ({ dashboard: "Dashboard", media: "Media", performance: "Performance", weather: "Weather", focus: "Focus timer", notes: "Notes" })
  readonly property var on: Config.o.dashboard.tabs
  readonly property var saved: Config.get("dashboard.tabOrder")
  readonly property var gone: Config.get("dashboard.removedTabs")
  readonly property var shown: L.listed(saved, gone, ids, on)
  function turn(id, v) { Config.set("dashboard.tabs." + id, v) }
  function put(list) { Config.set("dashboard.tabOrder", L.reordered(saved, ids, list)) }
  spacing: Tk.spacing.extraSmall / 2
  z: 1

  ListEditor {
    ids: root.shown
    labelFor: id => root.names[id] || id
    isOn: id => !!root.on[id]
    onItemMoved: (from, to) => root.put(L.moved(root.shown, from, to))
    onItemRemoved: id => { Config.set("dashboard.removedTabs", L.without(root.gone, id).concat([id])); root.turn(id, false) }
    onItemToggled: (id, v) => root.turn(id, v)
  }
  DialogSelectButton {
    settings: root.settings
    icon: "add"
    label: "Add tab"
    header: "Add new tab"
    acceptLabel: "Add"
    options: L.spare(root.gone, root.ids, root.on).map(id => ({ id: id, label: root.names[id] || id }))
    onChosen: id => {
      root.put(L.without(root.shown, id).concat([id]))
      Config.set("dashboard.removedTabs", L.without(root.gone, id))
      root.turn(id, true)
    }
  }
}
