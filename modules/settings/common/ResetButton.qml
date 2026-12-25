import QtQuick
import "../../.."

// The fork's nexus/common/PerMonitorStatusChip.qml: a small arrow after a
// row's label that puts its setting back. The fork shows it for whatever its
// config file sets; Omacale's file always holds every key, so here it is
// there while the value is not the default one.
IconButton {
  id: root
  property string key: ""
  signal restored()
  type: "text"
  icon: "restart_alt"
  iconSize: Tk.iconSize.small
  inactiveOnColour: Colours.m3tertiary
  visible: key !== "" && !Config.isDefault(key)
  onClicked: { Config.reset(key); restored() }
}
