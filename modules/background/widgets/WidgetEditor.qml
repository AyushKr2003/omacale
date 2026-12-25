import QtQuick
import "../../.."
import "../../../core/WidgetGrid.js" as G
import "../../../core/EditorModel.js" as E

// The fork's WidgetQuickPopover.qml: a desktop widget's options, the same ones
// as Settings' "Widget customization" (WidgetGrid.js optionRows).
DeskEditor {
  id: root
  // A Repeater over these rebuilds with the type only, never with a value.
  readonly property string cardType: card ? card.type : ""
  readonly property var meta: cardType ? G.TYPES[cardType] : null
  readonly property var entry: card && card.entry ? card.entry : ({})
  readonly property string cardId: card ? card.modelData : ""

  icon: meta ? meta.icon : "widgets"
  title: meta ? G.nameOf(entry, DeskWidgets.entries) : ""
  subtitle: {
    if (!card) return ""
    const parts = []
    if (meta && meta.sizes.length) {
      const s = G.scaleOf(entry)
      parts.push(G.sizeLabel(card.size))
      if (s !== 1) parts.push(s.toFixed(2).replace(/0$/, "") + "\u00d7")
    }
    parts.push(entry.style || "Default (" + DeskWidgets.cfg.surfaceStyle + ")")
    return parts.join(" \u00b7 ")
  }
  shape: card ? card.shape : "cookie9"
  page: "deskWidgets"
  multi: !!meta && !!meta.multi
  blurred: DeskWidgets.cfg.blur
  rows: cardType ? E.widgetRows(G.optionRows(cardType)).filter(r => !(cardType === "sticker" && r.id === "style")) : []
  read: row => row.id === "outerShape" ? (card ? card.shape : "") : G.optionValue(row, entry)
  shows: row => row.id === "outerShape" && cardType === "customText" ? !!entry.options && entry.options.backdropMode === "shape" : G.optionShown(row, entry)
  write: (row, value) => {
    const p = G.optionPatch(row, value, entry)
    if (!p || !cardId) return false
    DeskWidgets.patch(cardId, p)
    return true
  }
  onBlurToggled: Config.set("background.desktopWidgets.blur", !DeskWidgets.cfg.blur)
  onFileWanted: title => { if (card && card.host) card.host.pickFile(cardId, title) }
  onHideRequested: DeskWidgets.patch(cardId, { enabled: false })
  onDuplicateRequested: { DeskWidgets.duplicate(cardId); DeskWidgets.selected = "" }
  onRemoveRequested: DeskWidgets.remove(cardId)
}
