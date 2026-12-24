import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../.."

// Caelestia bar/popouts/PeripheralBattery.qml: each peripheral's type icon,
// name and charge, in error colours when it is low.
ColumnLayout {
  id: page
  property var popouts

  width: Tk.sizes.peripheralBatteryWidth
  spacing: Tk.spacing.medium

  PopoutTitle { text: "Peripheral batteries" }

  PopoutCard {
    spacing: Tk.spacing.small
    Repeater {
      model: ScriptModel { values: Peripherals.devices }
      RowLayout {
        id: row
        required property var modelData
        readonly property bool low: Peripherals.isLow(modelData)
        Layout.fillWidth: true
        spacing: Tk.spacing.medium
        MIcon {
          text: Peripherals.typeIcon(row.modelData)
          size: Tk.iconSize.medium
          color: row.low ? Colours.m3error : Colours.m3onSurface
        }
        MText {
          Layout.fillWidth: true
          text: Peripherals.label(row.modelData)
          color: row.low ? Colours.m3error : Colours.m3onSurface
          elide: Text.ElideRight
        }
        MIcon {
          visible: Peripherals.isCharging(row.modelData)
          text: "bolt"
          size: Tk.iconSize.small
          fill: 1
          color: Colours.m3primary
        }
        MText {
          text: Math.round(row.modelData.percentage * 100) + "%"
          color: row.low ? Colours.m3error : Colours.m3onSurfaceVariant
          weight: Font.Medium
        }
      }
    }
    MText {
      visible: Peripherals.devices.length === 0
      Layout.fillWidth: true
      text: "No devices with a battery"
      color: Colours.m3onSurfaceVariant
    }
  }
}
