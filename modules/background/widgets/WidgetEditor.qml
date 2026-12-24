import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/WidgetGrid.js" as G

// The options of the widget picked while arranging (the fork's
// WidgetQuickPopover.qml), beside its card.
Rectangle {
  id: root
  property Item card
  property var area
  readonly property var meta: G.TYPES[card.type]
  readonly property real gap: Tk.spacing.medium
  readonly property bool fitsRight: card.x + card.width + gap + width <= area.right

  function set(p) { DeskWidgets.patch(card.modelData, p) }

  width: Tk.px(300)
  height: col.implicitHeight + Tk.padding.large * 2
  x: G.clamp(fitsRight ? card.x + card.width + gap : card.x - gap - width, area.left, area.right - width)
  y: G.clamp(card.y, area.top, area.bottom - height)
  radius: Tk.rounding.extraLarge
  color: Colours.palette.m3surfaceContainer
  border.width: 1
  border.color: Colours.m3outlineVariant
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  component Head: MText { Layout.topMargin: Tk.spacing.small; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }

  ColumnLayout {
    id: col
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Tk.padding.large
    spacing: Tk.spacing.small

    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      MIcon { text: root.meta.icon; size: Tk.iconSize.medium; fill: 1; color: Colours.m3primary }
      MText { Layout.fillWidth: true; text: root.meta.label; font.pointSize: Tk.title.small; elide: Text.ElideRight }
      IconButton { type: "text"; icon: "visibility_off"; iconSize: Tk.iconSize.small; onClicked: root.set({ enabled: false }) }
      IconButton { type: "text"; icon: "close"; iconSize: Tk.iconSize.small; onClicked: DeskWidgets.selected = "" }
    }
    Head { text: "Size" }
    Row {
      spacing: Tk.spacing.small
      Repeater {
        model: root.meta.sizes
        FocusChip {
          required property string modelData
          clickable: true
          // Read as width by height, like everything else on screen.
          text: G.cols(modelData) + " × " + G.rows(modelData)
          on: root.card.size === modelData
          onClicked: root.set({ sizeMode: modelData })
        }
      }
    }
    Head { text: "Style" }
    Row {
      spacing: Tk.spacing.small
      Repeater {
        model: [{ v: "", t: "Default" }, { v: "glass", t: "Glass" }, { v: "blur", t: "Blur" }, { v: "material", t: "Solid" }]
        FocusChip {
          required property var modelData
          clickable: true
          text: modelData.t
          on: (root.card.entry.style || "") === modelData.v
          onClicked: root.set({ style: modelData.v })
        }
      }
    }
    Head { visible: root.card.size === "1x1" && !root.meta.plain; text: "Shape" }
    Flow {
      visible: root.card.size === "1x1" && !root.meta.plain
      Layout.fillWidth: true
      spacing: Tk.spacing.small
      Repeater {
        model: G.SHAPES
        Item {
          id: pick
          required property string modelData
          readonly property bool on: root.card.shape === modelData
          width: Tk.px(28)
          height: width
          MShape { visible: pick.modelData !== "rounded"; anchors.fill: parent; shape: visible ? pick.modelData : "circle"; color: pick.on ? Colours.m3primary : Colours.m3secondaryContainer }
          Rectangle { visible: pick.modelData === "rounded"; anchors.fill: parent; radius: Tk.rounding.small; color: pick.on ? Colours.m3primary : Colours.m3secondaryContainer }
          StateLayer { radius: width / 2; onClicked: root.set({ options: { outerShape: pick.modelData } }) }
        }
      }
    }
    RowLayout {
      Layout.fillWidth: true
      Layout.topMargin: Tk.spacing.small
      MText { Layout.fillWidth: true; text: "Scale"; font.pointSize: Tk.label.small; color: Colours.m3onSurfaceVariant }
      IconButton { type: "tonal"; icon: "remove"; iconSize: Tk.iconSize.small; disabled: value.now <= G.MIN_SCALE; onClicked: value.step(-0.1) }
      MText {
        id: value
        readonly property real now: G.scaleOf(root.card.entry)
        function step(d) { const v = G.itemScale(now + d); root.set({ options: { scale: v === 1 ? null : v } }) }
        Layout.preferredWidth: Tk.px(44)
        horizontalAlignment: Text.AlignHCenter
        text: Math.round(now * 100) + "%"
      }
      IconButton { type: "tonal"; icon: "add"; iconSize: Tk.iconSize.small; disabled: value.now >= G.MAX_SCALE; onClicked: value.step(0.1) }
    }
  }
}
