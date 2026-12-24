import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../core/WidgetGrid.js" as G

// Settings › Panels › Desktop: which widgets show, and the way to arrange
// them (Settings has to close for that). Multi-instance types (image, sticker,
// text) can be added more than once and removed one by one.
ColumnLayout {
  id: root
  property var row
  property var settings
  property bool first
  property bool last
  readonly property var types: Object.keys(G.TYPES)
  spacing: Tk.spacing.extraSmall / 2

  function copyLabel(type, entry) {
    const o = entry && entry.options ? entry.options : ({})
    if (type === "customText") {
      const t = String(o.content !== undefined ? o.content : (o.text || "")).replace(/\s+/g, " ").trim()
      return t || "Empty text"
    }
    const name = G.baseName(o.path)
    return name || (type === "sticker" ? "No sticker" : "No image")
  }

  RowButton {
    first: root.first
    icon: "drag_pan"
    text: "Arrange widgets"
    subtext: "Move, resize and restyle them on the desktop. A right click on a widget does the same"
    trailingIcon: "chevron_right"
    onClicked: { root.settings.closeRequested(); DeskWidgets.arrange(true) }
  }
  Repeater {
    model: root.types
    Loader {
      id: slot
      required property string modelData
      required property int index
      readonly property bool isLastType: index === root.types.length - 1
      Layout.fillWidth: true
      sourceComponent: G.isMultiType(modelData) ? multiRow : singleRow

      Component {
        id: singleRow
        RowToggle {
          last: root.last && slot.isLastType
          text: G.TYPES[slot.modelData].label
          checked: DeskWidgets.isOn(slot.modelData)
          onToggled: c => DeskWidgets.setOn(slot.modelData, c)
        }
      }

      Component {
        id: multiRow
        ColumnLayout {
          id: multiCol
          readonly property var copies: DeskWidgets.copiesOf(slot.modelData)
          spacing: Tk.spacing.extraSmall / 2

          ConnectedRect {
            Layout.fillWidth: true
            last: root.last && slot.isLastType && multiCol.copies.length === 0
            implicitHeight: addRow.implicitHeight + Tk.padding.medium * 2
            RowLayout {
              id: addRow
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              anchors.leftMargin: Tk.padding.largeIncreased
              anchors.rightMargin: Tk.padding.largeIncreased
              spacing: Tk.spacing.medium
              MIcon { text: G.TYPES[slot.modelData].icon; size: Tk.iconSize.medium; fill: 1; color: Colours.m3onSurfaceVariant }
              RowLabel {
                Layout.fillWidth: true
                text: G.TYPES[slot.modelData].label
                subtext: multiCol.copies.length === 0 ? "" : multiCol.copies.length === 1 ? "1 copy" : multiCol.copies.length + " copies"
              }
              IconTextButton {
                type: "tonal"
                isRound: true
                icon: "add"
                text: "Add"
                onClicked: DeskWidgets.add(slot.modelData)
              }
            }
          }

          Repeater {
            model: multiCol.copies
            ConnectedRect {
              id: copyRect
              required property var modelData
              required property int index
              Layout.fillWidth: true
              last: root.last && slot.isLastType && index === multiCol.copies.length - 1
              implicitHeight: Math.max(copyLbl.implicitHeight, copySw.implicitHeight, copyDel.implicitHeight) + Tk.padding.small * 2
              RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Tk.padding.largeIncreased + Tk.spacing.medium
                anchors.rightMargin: Tk.padding.medium
                spacing: Tk.spacing.small
                MText {
                  id: copyLbl
                  Layout.fillWidth: true
                  Layout.minimumWidth: 0
                  text: root.copyLabel(slot.modelData, copyRect.modelData)
                  font.pointSize: Tk.body.small
                  color: copyRect.modelData.enabled !== false ? Colours.m3onSurface : Colours.m3onSurfaceVariant
                  elide: Text.ElideRight
                  maximumLineCount: 1
                }
                MSwitch {
                  id: copySw
                  inRow: true
                  cLayer: 2
                  checked: copyRect.modelData.enabled !== false
                  onToggled: c => DeskWidgets.patch(copyRect.modelData.id, { enabled: c })
                }
                IconButton {
                  id: copyDel
                  type: "text"
                  icon: "delete"
                  iconSize: Tk.iconSize.small
                  inactiveOnColour: Colours.m3error
                  onClicked: DeskWidgets.remove(copyRect.modelData.id)
                }
              }
            }
          }
        }
      }
    }
  }
}
