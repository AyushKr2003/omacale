import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/ListOrder.js" as L

// The quick toggle list of the fork's nexus/pages/panels/UtilitiesPanel.qml.
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  readonly property var ids: Object.keys(names)
  readonly property var names: ({ wifi: "Wi-Fi", bluetooth: "Bluetooth", mic: "Microphone", settings: "Settings", gameMode: "Game mode", dnd: "Do not disturb", nightlight: "Night mode", focus: "Focus timer" })
  readonly property var on: Config.o.utilities.toggles
  readonly property var saved: Config.get("utilities.toggleOrder")
  readonly property var gone: Config.get("utilities.removedToggles")
  readonly property var shown: L.listed(saved, gone, ids, on)
  function turn(id, v) { Config.set("utilities.toggles." + id, v) }
  function put(list) { Config.set("utilities.toggleOrder", L.reordered(saved, ids, list)) }
  spacing: Tk.spacing.extraSmall / 2
  z: 1

  ListEditor {
    ids: root.shown
    labelFor: id => root.names[id] || id
    isOn: id => !!root.on[id]
    onItemMoved: (from, to) => root.put(L.moved(root.shown, from, to))
    onItemRemoved: id => { Config.set("utilities.removedToggles", L.without(root.gone, id).concat([id])); root.turn(id, false) }
    onItemToggled: (id, v) => root.turn(id, v)
  }
  DialogSelectButton {
    settings: root.settings
    icon: "add"
    label: "Add entry"
    header: "Add new entry"
    acceptLabel: "Add"
    options: L.spare(root.gone, root.ids, root.on).map(id => ({ id: id, label: root.names[id] || id }))
    onChosen: id => {
      root.put(L.without(root.shown, id).concat([id]))
      Config.set("utilities.removedToggles", L.without(root.gone, id))
      root.turn(id, true)
    }
  }
}
