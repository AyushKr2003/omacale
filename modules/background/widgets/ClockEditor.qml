import QtQuick
import "../../.."
import "../../../core/ClockModel.js" as CM
import "../../../core/EditorModel.js" as E

// The fork's ClockQuickPopover.qml: the desktop clock's options.
DeskEditor {
  id: root
  readonly property var cfg: DeskWidgets.clockCfg
  readonly property string base: "background.desktopClock."
  icon: "schedule"
  title: "Desktop Clock"
  subtitle: E.labelOf(rows[0].options, cfg.style) + " \u00b7 " + E.show(cfg.scale, "\u00d7")
  shape: cfg.style === "cookie" ? CM.resolveCookieShape(cfg.options.shape) : "cookie9"
  page: "deskClock"
  custom: cfg.x >= 0 && cfg.y >= 0
  blurred: cfg.background.blur
  rows: E.clockRows(Object.keys(CM.COOKIE_SHAPES).map(k => ({ value: k, shape: CM.COOKIE_SHAPES[k] })))
  read: row => Config.get(base + row.id)
  write: (row, value) => Config.set(base + row.id, value)
  onBlurToggled: Config.set(base + "background.blur", !cfg.background.blur)
  onResetPositionRequested: DeskWidgets.resetClockPos()
  onHideRequested: Config.set(base + "enabled", false)
}
