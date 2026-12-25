import QtQuick
import QtQuick.Layouts
import "../../.."

// Caelestia SelectRow: a tonal split button showing the current choice; the
// chevron half opens a menu. Bound to a Config key when `row.key` is set;
// otherwise drive `value` and handle `picked` (default apps, ...).
ConnectedRect {
  id: root
  property var row
  property var settings
  property string value: row.key ? String(Config.get(row.key)) : ""
  signal picked(string value)
  // Options are strings; a numeric setting (the scale presets) stores a number.
  function choose(v) {
    if (root.row.key) Config.set(root.row.key, typeof Config.get(root.row.key) === "number" ? Number(v) : v)
    alsoReset()
    root.picked(v)
  }
  // `row.reset`: what goes with the choice (a preset drops the dragged place).
  function alsoReset() { if (root.row.reset) for (const k in root.row.reset) Config.set(k, root.row.reset[k]) }

  implicitHeight: Math.max(lbl.implicitHeight, pill.implicitHeight) + Tk.padding.medium * 2

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: Tk.padding.largeIncreased
    anchors.rightMargin: Tk.padding.largeIncreased
    spacing: Tk.spacing.medium
    MIcon { visible: !!root.row.icon; text: root.row.icon || ""; size: Tk.iconSize.medium; fill: 1; color: Colours.m3onSurfaceVariant }
    RowLabel {
      id: lbl
      Layout.fillWidth: true
      text: root.row.label
      subtext: root.row.where ? root.row.where + (root.row.subtext ? " · " + root.row.subtext : "") : (root.row.subtext || "")
      resetKey: root.row.key || ""
      onRestored: root.alsoReset()
    }
    SelectPill {
      id: pill
      settings: root.settings
      options: root.row.options || []
      value: root.value
      onPicked: v => root.choose(v)
    }
  }
}
