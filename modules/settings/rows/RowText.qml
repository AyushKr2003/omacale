import QtQuick
import QtQuick.Layouts
import "../../.."

// Caelestia TextFieldRow. Bound to a Config key when `row.key` is set;
// otherwise drive `value` and handle `edited`.
ConnectedRect {
  id: root
  property var row
  property var settings
  property string value: row.key ? String(Config.get(row.key)) : ""
  property string error: ""
  signal edited(string value)
  function put(v) {
    if (v === root.value && !error) return
    if (row.key) Config.set(row.key, v)
    edited(v)
  }

  implicitHeight: Math.max(lbl.implicitHeight, field.implicitHeight) + Tk.padding.medium + Math.max(0, Tk.padding.large - field.verticalPadding) * 2

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: Tk.padding.largeIncreased
    anchors.rightMargin: Tk.padding.largeIncreased
    spacing: Tk.spacing.medium
    RowLabel { id: lbl; Layout.fillWidth: true; text: root.row.label; wrong: root.error !== ""; subtext: root.error ? root.error : root.row.where ? root.row.where + (root.row.subtext ? " · " + root.row.subtext : "") : (root.row.subtext || ""); resetKey: root.row.key || "" }
    // Caelestia TextFieldRow: an outlined field, 250 wide, capped at half the row.
    OutlinedField {
      id: field
      Layout.preferredWidth: Tk.px(250)
      Layout.maximumWidth: root.width / 2
      Layout.alignment: Qt.AlignVCenter
      verticalPadding: Tk.padding.small
      text: root.value
      wrong: root.error !== ""
      placeholderText: root.row.placeholder || ""
      onEditingFinished: root.put(text.trim() || (root.row.key === "launcher.actionPrefix" ? ">" : root.row.key === "launcher.menuPrefix" ? ":" : ""))
    }
  }
}
