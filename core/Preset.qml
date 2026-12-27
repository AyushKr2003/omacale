pragma Singleton
import QtQuick
import Quickshell.Services.UPower
import ".."

// Active preset layer (Settings › Presets), Omacale's own. A preset is a
// layer over the user's settings, never a bulk write: only `preset.active`
// chooses it, and any unknown value counts as "default". The one reader of
// Config.o.preset.
QtObject {
  id: root

  readonly property QtObject cfg: Config.o.preset
  readonly property bool winter: cfg.active === "winter"
  readonly property bool snow: winter && cfg.snow
  readonly property real amount: Math.max(0, Math.min(1, cfg.snowAmount))
  readonly property bool snowing: snow && (cfg.snowOnBattery || !UPower.onBattery)
  readonly property bool barSnow: winter && cfg.barSnow
  readonly property bool moving: winter && (cfg.snowOnBattery || !UPower.onBattery)
}
