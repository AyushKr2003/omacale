pragma Singleton
import QtQuick
import Quickshell.Services.UPower
import ".."

// Batteries of mice, keyboards, headsets, controllers and the like, for the bar's
// peripheral battery icon and its popout (the fork's PeripheralBatteryStatus.qml).
QtObject {
  id: root

  // Everything UPower knows of that isn't the laptop's own battery or a charger.
  readonly property var all: UPower.devices.values.filter(d => d && !d.isLaptopBattery && d.type !== UPowerDeviceType.LinePower && d.isPresent)
  // The ones on show (Settings can leave some out).
  readonly property var devices: all.filter(d => !isExcluded(d))

  function isExcluded(d) {
    const x = Config.o.bar.peripheralBatteryExcluded || []
    return Array.from(x).some(e => e === d.model || e === d.nativePath)
  }
  function isCharging(d) { return d.state === UPowerDeviceState.Charging || d.state === UPowerDeviceState.PendingCharge }
  function isLow(d) { return d.percentage <= 0.2 }
  function batteryIcon(d) {
    if (isCharging(d)) return "battery_charging_full"
    if (d.state === UPowerDeviceState.FullyCharged) return "battery_full"
    return Sys.batteryIcon(d.percentage, false)
  }
  function typeIcon(d) {
    switch (d.type) {
    case UPowerDeviceType.Mouse:
    case UPowerDeviceType.Touchpad: return "mouse"
    case UPowerDeviceType.Keyboard: return "keyboard"
    case UPowerDeviceType.Headset:
    case UPowerDeviceType.Headphones: return "headphones"
    case UPowerDeviceType.GamingInput: return "sports_esports"
    case UPowerDeviceType.Pen: return "stylus"
    case UPowerDeviceType.Speakers:
    case UPowerDeviceType.OtherAudio: return "speaker"
    case UPowerDeviceType.Phone: return "smartphone"
    }
    return "battery_full"
  }
  function label(d) { return d.model || "Device" }
}
