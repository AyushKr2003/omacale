import QtQuick
import QtQuick.Layouts
import "../../.."

// Caelestia SliderRow: label and value on top, a slider underneath. Bound to
// a Config key when `row.key` is set; otherwise drive `value` and handle
// `edited`.
ConnectedRect {
  id: root
  property var row
  property var settings
  property real value: row.key ? Number(Config.get(row.key)) : 0
  signal edited(real value)
  readonly property real frac: (value - row.from) / (row.to - row.from)
  // `decimals` prints the value as the fork does ("1.16x", "45ms", "10.0").
  function fmt(v) {
    if (row.unit === "%") return Math.round(v * 100) + "%"
    if (row.decimals !== undefined) return v.toFixed(row.decimals) + (row.unit || "")
    if (row.unit === "x") return v.toFixed(2).replace(/0$/, "") + "×"
    if (row.unit === "px") return Math.round(v) + " px"
    return String(v)
  }
  function valueAt(f) {
    const s = row.step || 0.01
    const v = Math.round((row.from + f * (row.to - row.from)) / s) * s
    return Number(Math.max(row.from, Math.min(row.to, v)).toFixed(4))
  }
  function setFrac(f) {
    const v = valueAt(f)
    if (row.key) Config.set(row.key, v)
    edited(v)
  }
  // `commit: "release"` writes only when the drag ends, for settings that
  // re-lay out Settings itself (the scale) and would move the slider away
  // from the pointer mid-drag. The label still follows the drag.
  readonly property bool onRelease: row.commit === "release"
  readonly property real shown: onRelease && slider.dragging ? valueAt(slider.pos) : value

  implicitHeight: col.implicitHeight + Tk.padding.large + Tk.padding.largeIncreased

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: Tk.padding.largeIncreased
    anchors.rightMargin: Tk.padding.largeIncreased
    anchors.topMargin: Tk.padding.large
    anchors.bottomMargin: Tk.padding.largeIncreased
    spacing: Tk.spacing.medium
    MIcon { visible: !!root.row.icon; text: root.row.icon || ""; size: Tk.iconSize.medium; color: Colours.m3onSurfaceVariant }
    ColumnLayout {
      id: col
      Layout.fillWidth: true
      spacing: Tk.spacing.medium
      RowLayout {
        Layout.fillWidth: true
        spacing: Tk.spacing.small
        RowLabel {
          Layout.fillWidth: true
          text: root.row.where ? root.row.where + " · " + root.row.label : root.row.label
          resetKey: root.row.key || ""
        }
        MText { text: root.fmt(root.shown); color: Colours.m3outline }
      }
      MSlider {
        id: slider
        Layout.fillWidth: true
        interactionOnMove: !root.onRelease
        implicitHeight: Tk.padding.medium * 2
        radius: Tk.rounding.small
        value: root.frac
        onMoved: v => root.setFrac(v)
        WheelHandler { onWheel: e => root.setFrac(Math.max(0, Math.min(1, root.frac + (e.angleDelta.y > 0 ? 0.05 : -0.05)))) }
      }
    }
  }
}
