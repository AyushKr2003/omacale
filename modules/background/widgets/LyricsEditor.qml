import QtQuick
import "../../.."
import "../../../core/LyricsModel.js" as LM
import "../../../core/EditorModel.js" as E

// The fork's LyricsQuickPopover.qml: the desktop lyrics' options.
DeskEditor {
  id: root
  readonly property var cfg: DeskWidgets.lyricsCfg
  readonly property string base: "background.desktopLyrics."
  icon: "lyrics"
  title: "Desktop Lyrics"
  subtitle: E.labelOf(rows[0].options, cfg.style) + (Sys.lyricsState === "ready" ? (Sys.lyricsSync === "word" ? " \u00b7 Word by word" : " \u00b7 Line by line") : "")
  shape: "rounded"
  page: "deskLyrics"
  custom: cfg.x >= 0 && cfg.y >= 0
  rows: E.lyricsRows()
  // 0 lines is "as the style has it": show which that is.
  read: row => row.id === "options.lineCount" ? LM.resolveLineCount(cfg.options.lineCount, cfg.style) : Config.get(base + row.id)
  write: (row, value) => Config.set(base + row.id, row.number ? Number(value) : value)
  onResetPositionRequested: DeskWidgets.resetLyricsPos()
  onHideRequested: Config.set(base + "enabled", false)
}
